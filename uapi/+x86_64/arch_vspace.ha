// Capabilities for page tables on this architecture, from largest to smallest.
export const page_table_types = [
	ctype::PT,	// L1PT
	ctype::PD,	// L2PT
	ctype::PDPT,	// L3PT
];
