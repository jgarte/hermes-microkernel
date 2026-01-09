#include <assert.h>
#include <string.h>
#include "bprintf.h"
#include "fs.h"
#include "modules.h"
#include "wstr.h"
#include "zlib.h"

#define MAX_MODS 16
#define BUFSIZ 16384

struct efi_module {
	struct module;
	char16_t *name;
};

static void *zalloc(void *opaque, unsigned int items, unsigned int size) {
	efi_boot_services *bsvc = opaque;
	void *data;
	int st = bsvc->AllocatePool(EfiLoaderData, items * size, &data);
	if (st != EFI_SUCCESS) {
		bprintfln("Failed to allocate zlib memory");
		return NULL;
	}
	memset(data, 0, items * size);
	return data;
}

static void zfree(void *opaque, void *address) {
	efi_boot_services *bsvc = opaque;
	bsvc->FreePool(address);
}

// Computes the inflated size of a compressed file. Reads the entire file and
// then seeks back to the start.
static size_t inflate_size(
	efi_boot_services *bsvc,
	efi_file_protocol *f,
	size_t uncompressed)
{
	bool magic = false;
	static unsigned char in[BUFSIZ];
	static unsigned char out[BUFSIZ];

	z_stream st = {0};
	st.zalloc = &zalloc;
	st.zfree = &zfree;
	st.opaque = bsvc;
	st.avail_in = 0;
	st.next_in = Z_NULL;

	int ret = inflateInit2(&st, 16+MAX_WBITS);
	if (ret != Z_OK) {
		bprintfln("zlib error: %d", ret);
		return 0;
	}

	size_t n = 0;
	do {
		st.avail_in = read(f, in, BUFSIZ);
		if (st.avail_in == 0) {
			break;
		}
		st.next_in = in;

		// Check for gzip magic number and return the uncompressed size
		// if this is not compressed.
		if (!magic) {
			if (in[0] != 0x1f || in[1] != 0x8b || in[2] != 0x08) {
				ret = Z_STREAM_END;
				n = uncompressed;
				goto exit;
			}
			magic = true;
		}

		do {
			st.avail_out = BUFSIZ;
			st.next_out = out;

			ret = inflate(&st, Z_NO_FLUSH);
			assert(ret != Z_STREAM_ERROR);

			switch (ret) {
			case Z_NEED_DICT:
			case Z_DATA_ERROR:
			case Z_MEM_ERROR:
				goto exit;
			}

			n += BUFSIZ - st.avail_out;
		} while (st.avail_out == 0);

	} while (ret != Z_STREAM_END);

exit:
	if (ret != Z_STREAM_END) {
		bprintfln("zlib error: %d", ret);
	}
	inflateEnd(&st);
	seek(f, 0);
	return n;
}

// Decompresses the given file into the memory at the provided location.
static size_t
inflate_load(
	efi_boot_services *bsvc,
	efi_file_protocol *f,
	uint8_t *out) {

	static unsigned char in[BUFSIZ];
	z_stream st = {0};
	st.zalloc = &zalloc;
	st.zfree = &zfree;
	st.opaque = bsvc;
	st.avail_in = 0;
	st.next_in = Z_NULL;

	int ret = inflateInit2(&st, 16+MAX_WBITS);
	if (ret != Z_OK) {
		bprintfln("zlib error: inflateInit2: %d", ret);
		return 0;
	}

	size_t n = 0;
	do {
		st.avail_in = read(f, in, BUFSIZ);
		if (st.avail_in == 0) {
			break;
		}
		st.next_in = in;

		do {
			st.avail_out = BUFSIZ;
			st.next_out = &out[n];

			ret = inflate(&st, Z_NO_FLUSH);
			assert(ret != Z_STREAM_ERROR);

			switch (ret) {
			case Z_NEED_DICT:
			case Z_DATA_ERROR:
			case Z_MEM_ERROR:
				goto exit;
			}

			n += BUFSIZ - st.avail_out;
		} while (st.avail_out == 0);

	} while (ret != Z_STREAM_END);

exit:
	if (ret != Z_STREAM_END) {
		bprintfln("zlib error: inflate: %d", ret);
	}
	inflateEnd(&st);
	seek(f, 0);
	return n;
}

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

		size_t fullsz = inflate_size(bsvc, file, mod->length);

		efi_physical_addr *data;
		st = bsvc->AllocatePool(EfiLoaderData,
			fullsz, (void **)&data);
		if (st != EFI_SUCCESS) {
			bprintfln("Failed to allocate file");
			return st;
		}
		if (mod->length < fullsz) {
			inflate_load(bsvc, file, (uint8_t *)data);
		} else {
			size_t n = read(file, data, mod->length);
			assert(n == mod->length);
		}
		mod->length = fullsz;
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
