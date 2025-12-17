// Converts an [[errno]] to a user-friendly string.
export fn strerror(err: errno) const str = {
	switch (err) {
	case EWRONGTYPE =>
		return "An incorrect resource type was used in an operation.";
	case ENOMEM =>
		return "Insufficient memory available for requested operation.";
	case EINVALID =>
		return "An invalid parameter was supplied for an operation.";
	case EINVALCADDR =>
		return "An invalid capability address was used.";
	case ERANGE =>
		return "A parameter exceeds the permissible range.";
	case EEXIST =>
		return "A resource already exists at the given address.";
	case ENOENT =>
		return "A required resource does not exist.";
	case EBUSY =>
		return "A required resource is currently in use.";
	case ENOTSUP =>
		return "The requested operation is not supported for this resource type.";
	case ENOSYS =>
		return "Invalid syscall.";
	case EFAULT =>
		return "Use of invalid address.";
	case EL1PT =>
		return "VSpace mapping is missing a required level 1 page table.";
	case EL2PT =>
		return "VSpace mapping is missing a required level 2 page table.";
	case EL3PT =>
		return "VSpace mapping is missing a required level 3 page table.";
	case EL4PT =>
		return "VSpace mapping is missing a required level 4 page table.";
	case EDESTROYED =>
		return "A required resource was destroyed during the requested operation.";
	case =>
		return "Unknown error";
	};
};
