MAIN     := mass-aid.tex
SECTIONS := $(shell find sections -name '*.tex')

# Smartpress Perfect Bound Booklet: 5.5" x 8.5"
# All dimensions in PostScript points (1 inch = 72 pt)
BLEED_PT      := 9    # 1/8" bleed on all four sides
PAGE_W_PT     := 396  # 5.5" trim width
PAGE_H_PT     := 612  # 8.5" trim height
INTERIOR_W_PT := 414  # trim + bleed: 5.5" + 2*(1/8") = 5.75"
INTERIOR_H_PT := 630  # trim + bleed: 8.5" + 2*(1/8") = 8.75"

# Cover spread geometry
# If page count or paper stock changes, update SPINE_IN and regenerate cover.tex
# accordingly (see comments at the top of cover.tex).
#   24 body pages + 2 cover sheets = 14 sheets total
#   100# cover + 100# text → Smartpress estimate: 0.09" spine
HINGE_PT := 18        # 1/4" hinge on each side of spine
SPINE_IN := 0.09

.PHONY: all clean

all: interior.pdf cover.pdf booklet.pdf

# Compile LaTeX source to the raw body PDF at trim size (5.5" x 8.5")
body.pdf: $(MAIN) $(SECTIONS)
	latexmk -pdf -jobname=body $(MAIN)

# Add 1/8" bleed on all four sides for Smartpress submission.
# The body content is offset by BLEED_PT points from the lower-left,
# producing equal bleed space on all edges.
#
# Smartpress safety margins (verify against source margins):
#   Spine (inner) edge : 3/8" from trim  -- source has 0.75in inner  ✓
#   Other three edges  : 1/4" from trim  -- source has 0.75in outer/top/bottom  ✓
interior.pdf: body.pdf
	gs -q -dBATCH -dNOPAUSE -sDEVICE=pdfwrite \
	   -dDEVICEWIDTHPOINTS=$(INTERIOR_W_PT) \
	   -dDEVICEHEIGHTPOINTS=$(INTERIOR_H_PT) \
	   -dFIXEDMEDIA \
	   -dAutoRotatePages=/None \
	   -sOutputFile=$@ \
	   -c "<</BeginPage {$(BLEED_PT) $(BLEED_PT) translate}>> setpagedevice" \
	   -f $<

# Assemble the two-page cover PDF for Smartpress submission:
#   Page 1 — exterior spread: back cover | spine (blank) | front cover
#   Page 2 — interior spread: blank
# See cover.tex for the full geometry breakdown.
cover.pdf: cover.tex cover/front.pdf cover/back.pdf
	latexmk -pdf -jobname=cover cover.tex

# Impose body.pdf as a print-at-home booklet: 2-up on landscape letter,
# pages arranged so sheets can be folded and stapled in order.
booklet.pdf: body.pdf
	pdfjam --outfile $@ --booklet true --paper letter --landscape $<

clean:
	latexmk -C -jobname=body $(MAIN)
	latexmk -C -jobname=cover cover.tex
	rm -f interior.pdf cover.pdf booklet.pdf
