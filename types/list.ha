// Linked list
export type list = struct {
	union {
		head: nullable *list,
		prev: nullable *list,
	},
	union {
		tail: nullable *list,
		next: nullable *list,
	},
};
