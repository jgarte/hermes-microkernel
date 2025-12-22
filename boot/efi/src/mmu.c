// See helios:rt/hare+x86_64.sc for x86_64 memory map
#include <assert.h>
#include <stddef.h>
#include <string.h>
#include "hboot.h"
#include "mmu.h"

#define IDENT_PDS	64
#define IDENT_START	0xFFFFFF8000000000
#define KERNEL_START	0xFFFFFFFFC0000000
#define IDENT_SIZE	IDENT_PDS * 1024 * 1024 * 1024
#define KERNEL_MAXVIRT	KERNEL_START + 512 * 4096

typedef uintptr_t page_table_t[512];
typedef page_table_t ident_table_t[IDENT_PDS];

static page_table_t *pml4 = NULL;
static page_table_t *pdpt = NULL;

// Identity map
static ident_table_t *pd_ident = NULL;

// Kernel map
static page_table_t *pd_kernel = NULL;
static page_table_t *pt_kernel = NULL;

static efi_status
alloc_page_table(efi_boot_services *bsvc, page_table_t **pt)
{
	// Ensure that kernel page tables are loaded in 32-bit address space in
	// order to start up APs
	efi_status st;
	efi_physical_addr phys = 0x100000000;
	st = bsvc->AllocatePages(AllocateMaxAddress, EfiLoaderData, 1, &phys);
	if (st != EFI_SUCCESS) {
		return st;
	}
	*pt = (page_table_t *)phys;
	memset(*pt, 0, sizeof(page_table_t));
	return EFI_SUCCESS;
}

efi_status
init_page_tables(efi_boot_services *bsvc)
{
	efi_status st;
	st = alloc_page_table(bsvc, &pml4);
	if (st != EFI_SUCCESS) {
		return st;
	}

	st = alloc_page_table(bsvc, &pdpt);
	if (st != EFI_SUCCESS) {
		return st;
	}

	st = alloc_page_table(bsvc, &pd_kernel);
	if (st != EFI_SUCCESS) {
		return st;
	}

	st = alloc_page_table(bsvc, &pt_kernel);
	if (st != EFI_SUCCESS) {
		return st;
	}

	efi_physical_addr phys = 0x100000000;
	st = bsvc->AllocatePages(AllocateMaxAddress, EfiLoaderData, IDENT_PDS, &phys);
	if (st != EFI_SUCCESS) {
		return st;
	}
	pd_ident = (ident_table_t *)phys;
	memset(pd_ident, 0, sizeof(page_table_t) * IDENT_PDS);
	return EFI_SUCCESS;
}

void
init_mmu()
{
	__asm__("cli");

	// Identity map lower half for EFI boot services
	(*pml4)[0] = (uintptr_t)pdpt | PDE_P | PDE_W;

	// Set up higher half physical identity map at 0xFFFFFF8000000000
	(*pml4)[511] = (uintptr_t)pdpt | PDE_P | PDE_W;
	for (size_t i = 0; i < IDENT_PDS; i++) {
		(*pdpt)[i] = (uintptr_t)(*pd_ident)[i] | PDE_P | PDE_W;
	}
	for (size_t i = 0; i < IDENT_PDS; i++)
	for (size_t j = 0; j < 512; j++) {
		uintptr_t phys = (uintptr_t)j * 0x200000 + i * 0x200000 * 512;
		(*pd_ident)[i][j] = phys | PDE_P | PDE_W | PDE_PS | PDE_G;
	}

	// Map kernel at 0xFFFFFFFFC0000000
	(*pdpt)[511] = (uintptr_t)pd_kernel | PDE_P | PDE_W;
	(*pd_kernel)[0] = (uintptr_t)pt_kernel | PDE_P | PDE_W;

	__asm__ volatile("movq %0, %%cr3" : : "r"(pml4) : "memory");
}

void
kmmap(uintptr_t virt, uintptr_t phys, uintptr_t flags)
{
	assert(phys % PAGE_SIZE == 0 && virt % PAGE_SIZE == 0);
	assert(virt >= KERNEL_START && virt < KERNEL_MAXVIRT);
	uintptr_t pti = (virt >> 12) & 0x1FFF;
	(*pt_kernel)[pti] = phys | flags | PT_P | PT_G;
}
