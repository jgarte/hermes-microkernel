#include <assert.h>
#include <string.h>
#include "bprintf.h"
#include "fs.h"
#include "modules.h"
#include "wstr.h"

#define MAX_MODS 16
#define BUFSIZ 16384

struct efi_module {
	struct module;
	char16_t *name;
};

// Bubble sort, who cares
static void
sort_modules(struct efi_module *mods, size_t n)
{
	bool swap = false;
	do {
		swap = false;
		for (size_t i = 1; i < n; ++i) {
			int q = wstrcmp(mods[i - 1].name, mods[i].name);
			if (q > 1) {
				struct efi_module m = mods[i];
				mods[i] = mods[i - 1];
				mods[i - 1] = m;
				swap = true;
			}
		}
		n--;
	} while (swap);
}

efi_status
load_modules(efi_boot_services *bsvc,
	struct context *ctx, efi_file_protocol *modules)
{
	efi_status st = EFI_SUCCESS;

	struct efi_module mods[MAX_MODS] = {0};

	size_t nmods = 0;
	for (size_t i = 0; i < MAX_MODS; ++i) {
		const efi_file_info *info = readdir(modules);
		if (info == NULL) {
			break;
		}

		if (info->Attribute & EFI_FILE_DIRECTORY ||
				wstrcmp(info->FileName, L".") == 0 ||
				wstrcmp(info->FileName, L"..") == 0) {
			continue;
		}

		char filename[256] = {0};
		conv(info->FileName, filename, sizeof(filename));
		bprintfln("Load boot module /modules/%s", filename);

		struct efi_module *mod = &mods[nmods++];
		mod->length = info->FileSize;

		size_t namelen = wstrlen(info->FileName) * 2 + 1;
		st = bsvc->AllocatePool(EfiLoaderData,
			namelen * 2 + 1, (void **)&mod->name);
		bsvc->CopyMem(mod->name, info->FileName, namelen * 2 + 1);
		
		efi_file_protocol *file = NULL;
		modules->Open(modules, &file, info->FileName,
			EFI_FILE_MODE_READ, 0);
		if (file == NULL) {
			bprintfln("Error loading module");
			return EFI_LOAD_ERROR;
		}

		efi_physical_addr *data;
		st = bsvc->AllocatePool(EfiLoaderData,
			mod->length, (void **)&data);
		if (st != EFI_SUCCESS) {
			bprintfln("Failed to allocate file");
			return st;
		}
		size_t n = read(file, data, mod->length);
		assert(n == mod->length);
		mod->phys = (uintptr_t)data;
	}

	sort_modules(mods, nmods);

	size_t slicesz = sizeof(struct module) * nmods;
	struct slice *slice = &ctx->mods;
	slice->length = nmods;
	slice->capacity = nmods;
	st = bsvc->AllocatePool(EfiLoaderData, slicesz, (void **)&slice->data);
	if (st != EFI_SUCCESS) {
		bprintfln("Failed to allocate modules slice");
		return st;
	}

	struct module *ctx_mods = slice->data;
	for (size_t i = 0; i < nmods; ++i) {
		bsvc->CopyMem(&ctx_mods[i], &mods[i], sizeof(struct module));
		bsvc->FreePool(mods[i].name);
	}

	return st;
}
