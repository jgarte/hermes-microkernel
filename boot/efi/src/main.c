#include <assert.h>
#include <efi/system-table.h>
#include <efi/types.h>
#include <string.h>
#include <stdio.h>
#include "bprintf.h"
#include "bootctx.h"
#include "fs.h"
#include "global.h"
#include "gop.h"
#include "hboot.h"
#include "load.h"
#include "mmap.h"
#include "mmu.h"
#include "modules.h"

efi_system_table *g_systab;
efi_handle *g_image;

efi_status
efi_main(efi_handle image, efi_system_table *systab)
{
	g_systab = systab;
	g_image = image;

	bprintfln("Booting x86_64 via EFI from %p", &efi_main);

	efi_status st;
	efi_boot_services *bsvc = systab->BootServices;

	struct context *ctx;
	assert(sizeof(*ctx) <= PAGE_SIZE);
	st = bsvc->AllocatePool(EfiLoaderData, sizeof(*ctx),
		(void **)&ctx);
	bsvc->SetMem(ctx, sizeof(*ctx), 0);

	// Find ACPI RSDP
	efi_guid acpi_20 = ACPI_20_TABLE_GUID;
	efi_guid acpi_10 = ACPI_TABLE_GUID;
	for (size_t i = 0; i < systab->NumberOfTableEntries; ++i) {
		const efi_configuration_table *conf = &systab->ConfigurationTable[i];
		if (memcmp(&conf->VendorGuid, &acpi_20, sizeof(efi_guid)) == 0) {
			ctx->rsdp = (uintptr_t)conf->VendorTable;
			break;
		}
		if (memcmp(&conf->VendorGuid, &acpi_10, sizeof(efi_guid)) == 0) {
			ctx->rsdp = (uintptr_t)conf->VendorTable;
			break;
		}
	}

	st = init_fs(image, systab);
	if (st != EFI_SUCCESS) {
		bprintfln("Error initializing EFI filesystem support: %d", st);
		return st;
	}

	st = init_page_tables(bsvc);
	if (st != EFI_SUCCESS) {
		bprintfln("Error allocating kernel page tables: %d", st);
		return st;
	}

	efi_file_protocol *kernel = open(L"\\hermes", EFI_FILE_MODE_READ, 0);
	if (kernel == NULL) {
		bprintfln("Error loading kernel from /hermes");
		return EFI_LOAD_ERROR;
	}
	bprintfln("Load kernel /hermes");

	kmain_t entry;
	st = kload(bsvc, kernel, &entry);
	if (st != EFI_SUCCESS) {
		bprintfln("Error loading kernel");
		return st;
	}

	close(kernel);

	efi_file_protocol *modules = open(L"\\modules", EFI_FILE_MODE_READ, 0);
	if (modules == NULL) {
		bprintfln("Error loading boot modules from /modules");
		return EFI_LOAD_ERROR;
	}

	st = load_modules(bsvc, ctx, modules);
	if (st != EFI_SUCCESS) {
		bprintfln("Error loading boot modules");
		return st;
	}
	close(modules);

	// TODO: fetch command line from EFI variables
	ctx->cmdline = (struct string){0};

	size_t map_key;
	st = collect_mmap(bsvc, ctx, &map_key);
	if (st != EFI_SUCCESS) {
		bprintfln("Error collecting EFI memory map: %d", st);
		return st;
	}

	st = init_gop(bsvc, ctx);
	if (st != EFI_SUCCESS) {
		bprintfln("Warning: failed to initialize GOP");
	}

	systab->BootServices->ExitBootServices(image, map_key);

	// Enable PSE, PAE in cr4
	uint64_t cr4;
	__asm__ volatile("movq %%cr4, %0" : "=r"(cr4) ::);
	cr4 |= (1 << 4) | (1 << 5);
	__asm__ volatile("movq %0, %%cr4" : : "r"(cr4) : "memory");

	init_mmu();

	entry(ctx);

	return EFI_LOAD_ERROR; // Unreachable
}
