include ../utEnv.mk

BINS = $(ALTI_HOME)/bin/lock-check$(BINEXT)
OBJS = $(TARGET_DIR)/ut/lock-check/lock-check.$(OBJEXT)

all: compile

compile: $(BINS)

$(BINS): $(OBJS)
	@echo " LD $@"
	$(LD) $(LFLAGS) $(LDOUT)$@ $^ $(LIBS)

$(OBJS): lock-check.c
	mkdir -p $(dir $@)
	$(COMPILE.c) $(CCOUT)$@ $<

install: compile

clean:
	$(RM) $(BINS) $(OBJS) $(OBJS:.$(OBJEXT)=.d)

-include $(OBJS:.$(OBJEXT)=.d)
