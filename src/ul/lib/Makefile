include ../ulEnv.mk

include $(DEV_DIR)/alticore.mk
include $(PD_DIR)/lib/pd_objs.mk
include $(ID_DIR)/lib/id_objs.mk
include $(MT_DIR)/lib/mt_objs.mk
include $(CM_DIR)/lib/cm_objs.mk
include $(UL_DIR)/lib/ul_objs.mk

# a makeshift compile flag :
# 	To suppress needless warnings.
# 	Because SUNWSPro generates "statement not reached" warning
# 	for every ACI_EXCEPTION().
#
ifeq "$(OS_TARGET)" "X86_SOLARIS"
	CFLAGS+=-erroff=E_STATEMENT_NOT_REACHED
endif

# a makeshift compile flag :
# 	To suppress annoying warning, "statement is unreachable"
#		"/home/shawn/work/altidev4/src/cm/cmi/cmi.c", line 105: warning #2111-D: 
#		          statement is unreachable
#			      ACI_EXCEPTION(InvalidModule);
#			      ^
ifeq "$(OS_TARGET)" "IA64_HP_HPUX"
	CFLAGS+=+W2111
endif

INCLUDES += $(foreach i, $(QP_DIR)/include $(MM_DIR)/include, $(IDROPT)$(i))
INCLUDES += $(IDROPT)$(ST_DIR)/include

LIBDIRS   += $(LDROPT)$(ALTI_HOME)/lib

all: msg lib

msg:
	$(MAKE) -C ../msg/

STAMP_ODBC  = .odbccli-built
STAMP_SHARD = .shardcli-built
STAMP_ACS   = .acs-built
STAMP_ALA   = .ala-built

# Temporary directories for extracting libalticore.a members.  Keeping them
# per-target makes the static CLI archives independent under parallel make.
UL_LIB_TMP = $(TARGET_DIR)/src/ul/lib
ODBCCLI_STATIC_TMP = $(UL_LIB_TMP)/odbccli-static
SHARDCLI_STATIC_TMP = $(UL_LIB_TMP)/shardcli-static
ALA_STATIC_TMP = $(UL_LIB_TMP)/ala-static

# Shared CLI libraries are not built on platforms without shared library support.
ifeq "$(NEED_SHARED_LIBRARY)" "no"
  ODBCCLI_SHARED_DEP =
  SHARDCLI_SHARED_DEP =
  ALA_SHARED_DEP =
else
  ODBCCLI_SHARED_DEP = $(ODBCCLI_SHLIB_PATH)
  SHARDCLI_SHARED_DEP = $(SHARDCLI_SHLIB_PATH)
  ALA_SHARED_DEP = $(ALA_SHLIB_PATH)
endif

# libacs_sl.so is not part of the default build (BUG-15883); use acslib_shared.
lib: $(STAMP_ODBC) $(STAMP_SHARD) $(STAMP_ACS) $(STAMP_ALA) $(UNIX_ODBC_SHLIB_PATH)
ifeq ($(compile64),1)
lib: $(UNIX_ODBC64_SHLIB_PATH)
endif

# --- static CLI libraries -------------------------------------------------
# The static archives contain libalticore.a members followed by the CLI
# objects.  Extraction into per-target temporary directories avoids races
# and stray *.o files in the source directory.

$(ODBCCLI_LIB_PATH): $(ODBCCLI_OBJS)
	$(Q) -$(RM) $@ $(ODBCCLI_STATIC_TMP)
	$(Q) mkdir -p $(ODBCCLI_STATIC_TMP)
ifeq "$(OS_TARGET)" "IBM_AIX"
  # BUG-31759
  # AIX needs X64 or X32 flag according to the compile bit
  ifeq ($(compile64),1)
	$(Q) cd $(ODBCCLI_STATIC_TMP) && $(AR) -x -X64 $(ALTICORE_LIBDIR)/$(LIBPRE)alticore.$(LIBEXT)
  else
	$(Q) cd $(ODBCCLI_STATIC_TMP) && $(AR) -x -X32 $(ALTICORE_LIBDIR)/$(LIBPRE)alticore.$(LIBEXT)
  endif
else # ifneq "$(OS_TARGET)" "IBM_AIX"
	$(Q) cd $(ODBCCLI_STATIC_TMP) && $(AR) -x $(ALTICORE_LIBDIR)/$(LIBPRE)alticore.$(LIBEXT)
endif
	$(Q) echo " AR $@"
	$(Q) $(AR) $(ARFLAGS) $@ $(ODBCCLI_STATIC_TMP)/*.$(OBJEXT) > /dev/null
	$(Q) $(RM) $(ODBCCLI_STATIC_TMP)
	$(Q) $(AR) $(ARFLAGS) $@ $(ODBCCLI_OBJS) > /dev/null

$(SHARDCLI_LIB_PATH): $(SHARDCLI_OBJS)
	$(Q) -$(RM) $@ $(SHARDCLI_STATIC_TMP)
	$(Q) mkdir -p $(SHARDCLI_STATIC_TMP)
ifeq "$(OS_TARGET)" "IBM_AIX"
  ifeq ($(compile64),1)
	$(Q) cd $(SHARDCLI_STATIC_TMP) && $(AR) -x -X64 $(ALTICORE_LIBDIR)/$(LIBPRE)alticore.$(LIBEXT)
  else
	$(Q) cd $(SHARDCLI_STATIC_TMP) && $(AR) -x -X32 $(ALTICORE_LIBDIR)/$(LIBPRE)alticore.$(LIBEXT)
  endif
else # ifneq "$(OS_TARGET)" "IBM_AIX"
	$(Q) cd $(SHARDCLI_STATIC_TMP) && $(AR) -x $(ALTICORE_LIBDIR)/$(LIBPRE)alticore.$(LIBEXT)
endif
	$(Q) echo " AR $@"
	$(Q) $(AR) $(ARFLAGS) $@ $(SHARDCLI_STATIC_TMP)/*.$(OBJEXT) > /dev/null
	$(Q) $(RM) $(SHARDCLI_STATIC_TMP)
	$(Q) $(AR) $(ARFLAGS) $@ $(SHARDCLI_OBJS) > /dev/null

$(ACS_LIB_PATH): $(ACS_OBJS)
	$(Q) -$(RM) $@
	$(Q) echo " AR $@"
	$(Q) $(AR) $(ARFLAGS) $@ $(ACS_OBJS) > /dev/null

$(ALA_LIB_PATH): $(ALA_OBJS)
	$(Q) -$(RM) $@ $(ALA_STATIC_TMP)
	$(Q) mkdir -p $(ALA_STATIC_TMP)
ifeq "$(OS_TARGET)" "IBM_AIX"
	$(Q) $(AR) $(ARFLAGS) $@ $(ALA_OBJS)
  ifeq ($(compile64),1)
	$(Q) cd $(ALA_STATIC_TMP) && $(AR) -x -X64 $(ALTICORE_LIBDIR)/$(LIBPRE)alticore.$(LIBEXT)
  else
	$(Q) cd $(ALA_STATIC_TMP) && $(AR) -x -X32 $(ALTICORE_LIBDIR)/$(LIBPRE)alticore.$(LIBEXT)
  endif
	$(Q) echo " AR $@"
	$(Q) $(AR) $(ARFLAGS) $@ $(ALA_STATIC_TMP)/*.$(OBJEXT) > /dev/null
	$(Q) $(RM) $(ALA_STATIC_TMP)
else # ifneq "$(OS_TARGET)" "IBM_AIX"
	$(Q) cd $(ALA_STATIC_TMP) && $(AR) -x $(ALTICORE_LIBDIR)/$(LIBPRE)alticore.$(LIBEXT)
	$(Q) echo " AR $@"
	$(Q) $(AR) $(ARFLAGS) $@ $(ALA_STATIC_TMP)/*.$(OBJEXT) > /dev/null
	$(Q) $(RM) $(ALA_STATIC_TMP)
	$(Q) $(AR) $(ARFLAGS) $@ $(ALA_OBJS) > /dev/null
endif

# --- shared CLI libraries -------------------------------------------------
$(ODBCCLI_SHLIB_PATH): $(ODBCCLI_SHOBJS)
ifeq "$(NEED_SHARED_LIBRARY)" "no"
	@echo "SKIP Shared Library Build"
else
	$(Q) -$(RM) $@
	$(Q) echo " SO $@"
ifeq "$(OS_TARGET)" "IBM_AIX"
    # BUG-31647
    ifeq ($(compile64),1)
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(ODBCCLI_SHOBJS) $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT) $(LIBOPT)curses$(LIBAFT) $(CLFLAGS)
    else
	$(Q) $(SOLINK.c) $(LIBDIRS) $(SOOUT)$@ $(ODBCCLI_SHOBJS) $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT) $(LIBOPT)curses$(LIBAFT) $(LIBOPT)gcc_s$(LIBAFT) $(CLFLAGS)
    endif # compile64=1
else
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(ODBCCLI_SHOBJS) $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT) $(CLFLAGS)
endif # IBM_AIX
endif

$(SHARDCLI_SHLIB_PATH): $(SHARDCLI_SHOBJS)
ifeq "$(NEED_SHARED_LIBRARY)" "no"
	@echo "SKIP Shared Library Build"
else
	$(Q) -$(RM) $@
	$(Q) echo " SO $@"
ifeq "$(OS_TARGET)" "IBM_AIX"
    # BUG-31647
    ifeq ($(compile64),1)
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(SHARDCLI_SHOBJS) $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT) $(LIBOPT)curses$(LIBAFT) $(CLFLAGS)
    else
	$(Q) $(SOLINK.c) $(LIBDIRS) $(SOOUT)$@ $(SHARDCLI_SHOBJS) $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT) $(LIBOPT)curses$(LIBAFT) $(LIBOPT)gcc_s$(LIBAFT) $(CLFLAGS)
    endif # compile64=1
else
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(SHARDCLI_SHOBJS) $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT) $(CLFLAGS)
endif # IBM_AIX
endif

# libacs_sl.so is not part of the default build (BUG-15883).
$(ACS_SHLIB_PATH): $(ACS_SHOBJS)
ifeq "$(NEED_SHARED_LIBRARY)" "no"
	@echo "SKIP Shared Library Build"
else
	$(Q) -$(RM) $@
	$(Q) echo " SO $@"
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(ACS_SHOBJS) $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT) $(CLFLAGS)
endif

$(ALA_SHLIB_PATH): $(ALA_SHOBJS)
ifeq "$(NEED_SHARED_LIBRARY)" "no"
	@echo "SKIP Shared Library Build"
else
	$(Q) -$(RM) $@
	$(Q) echo " SO $@"
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(ALA_SHOBJS) $(CLFLAGS) $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT)
endif

# --- stamp targets --------------------------------------------------------
$(STAMP_ODBC): $(ODBCCLI_LIB_PATH) $(ODBCCLI_SHARED_DEP)
	$(Q) touch $@

$(STAMP_SHARD): $(SHARDCLI_LIB_PATH) $(SHARDCLI_SHARED_DEP)
	$(Q) touch $@

$(STAMP_ACS): $(ACS_LIB_PATH)
	$(Q) touch $@

$(STAMP_ALA): $(ALA_LIB_PATH) $(ALA_SHARED_DEP)
	$(Q) touch $@

# ---------------------------------------------------------------
#  Legacy developer targets: thin aliases kept for compatibility.
#  File targets own the recipes, so these aliases build exactly the
#  requested static/shared library.
# ---------------------------------------------------------------
.PHONY: odbccli odbccli_static odbccli_static_build
.PHONY: odbccli_shared odbccli_shared_build
.PHONY: shardcli shardcli_static shardcli_static_build shardcli_shared
.PHONY: acslib acslib_static acslib_shared acs_shared_build
.PHONY: alalib alalib_static alalib_shared ala_shared_build ala_shared_build_aix

odbccli: $(STAMP_ODBC)
odbccli_static: $(ODBCCLI_LIB_PATH)
odbccli_static_build: $(ODBCCLI_LIB_PATH)
odbccli_shared: $(ODBCCLI_SHLIB_PATH)
odbccli_shared_build: $(ODBCCLI_SHLIB_PATH)

shardcli: $(STAMP_SHARD)
shardcli_static: $(SHARDCLI_LIB_PATH)
shardcli_static_build: $(SHARDCLI_LIB_PATH)
shardcli_shared: $(SHARDCLI_SHLIB_PATH)

acslib: $(STAMP_ACS)
acslib_static: $(ACS_LIB_PATH)
acslib_shared: $(ACS_SHLIB_PATH)
acs_shared_build: $(ACS_SHLIB_PATH)

alalib: $(ALA_LIB_PATH) $(ALA_SHARED_DEP)
alalib_static: $(ALA_LIB_PATH)
alalib_shared: $(ALA_SHLIB_PATH)
ala_shared_build: $(ALA_SHLIB_PATH)
ala_shared_build_aix: $(ALA_SHLIB_PATH)

################
# Unix ODBC
################
# Unix ODBC ����
################
unix_odbc: $(UNIX_ODBC_SHLIB_PATH)

$(UNIX_ODBC_SHLIB_PATH): $(UNIX_ODBC_OBJS)
	$(Q) echo " SO $@"
ifeq "$(OS_TARGET)" "X86_SOLARIS"
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(UNIX_ODBC_OBJS) $(CLFLAGS) -lxnet -lc -lnsl -lsocket $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT)
else
ifeq "$(OS_TARGET)" "SPARC_SOLARIS"
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(UNIX_ODBC_OBJS) $(CLFLAGS) -lc -lnsl -lsocket $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT)
else
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(UNIX_ODBC_OBJS) $(CLFLAGS) $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT)
endif
endif

#BUG-22936
unix_odbc64: $(UNIX_ODBC64_SHLIB_PATH)

$(UNIX_ODBC64_SHLIB_PATH): $(UNIX_ODBC64_OBJS)
	$(Q) echo " SO $@"
ifeq "$(OS_TARGET)" "X86_SOLARIS"
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(UNIX_ODBC64_OBJS) $(CLFLAGS) -lxnet -lc -lnsl -lsocket $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT)
else
ifeq "$(OS_TARGET)" "SPARC_SOLARIS"
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(UNIX_ODBC64_OBJS) $(CLFLAGS) -lc -lnsl -lsocket $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT)
else
	$(Q) $(SOLINK.c) $(SOOUT)$@ $(UNIX_ODBC64_OBJS) $(CLFLAGS) $(LDROPT)$(ALTICORE_LIBDIR) $(ALTICORE_LIBDIR)/$(LIBPRE)alticore_pic.$(LIBEXT)
endif
endif

clean_objlist:
	$(Q) -$(RM) $(OBJLIST)
	$(Q) touch $(OBJLIST)

# ------------------------------------------------
#  static odbccli
# ----------------------------------------------*/

quiet_cmd_cc_o_c_aoc = CC $@
      cmd_cc_o_c_aoc = mkdir -p $(dir $@); $(COMPILE.cc) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(INCLUDES) $(CCOUT)$@ $<

quiet_cmd_c_o_c_aoc = CC $@
      cmd_c_o_c_aoc = mkdir -p $(dir $@); $(COMPILE.c) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(INCLUDES) $(CCOUT)$@ $<

define COMPILE_IT_CC_AOC
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_cc_o_c_aoc)')
  $(Q) $(cmd_cc_o_c_aoc)
endef

define COMPILE_IT_C_AOC
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_c_o_c_aoc)')
  $(Q) $(cmd_c_o_c_aoc)
endef

$(TARGET_DIR)/%_aoc.$(OBJEXT): $(DEV_DIR)/%.c
	$(COMPILE_IT_C_AOC)

$(TARGET_DIR)/%_aoc.$(OBJEXT): $(DEV_DIR)/%.cpp
	$(COMPILE_IT_CC_AOC)

# ------------------------------------------------
#  static shardcli
# ----------------------------------------------*/

quiet_cmd_cc_o_c_sd_aoc = CC $@
      cmd_cc_o_c_sd_aoc = mkdir -p $(dir $@); $(COMPILE.cc) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(DEFOPT)COMPILE_SHARDCLI $(INCLUDES) $(CCOUT)$@ $<

quiet_cmd_c_o_c_sd_aoc = CC $@
      cmd_c_o_c_sd_aoc = mkdir -p $(dir $@); $(COMPILE.c) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(DEFOPT)COMPILE_SHARDCLI $(INCLUDES) $(CCOUT)$@ $<

define COMPILE_IT_CC_SD_AOC
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_cc_o_c_sd_aoc)')
  $(Q) $(cmd_cc_o_c_sd_aoc)
endef

define COMPILE_IT_C_SD_AOC
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_c_o_c_sd_aoc)')
  $(Q) $(cmd_c_o_c_sd_aoc)
endef

$(TARGET_DIR)/%_sd_aoc.$(OBJEXT): $(DEV_DIR)/%.c
	$(COMPILE_IT_C_SD_AOC)

$(TARGET_DIR)/%_sd_aoc.$(OBJEXT): $(DEV_DIR)/%.cpp
	$(COMPILE_IT_CC_SD_AOC)

# ------------------------------------------------
#  dynamic odbccli
# ----------------------------------------------*/

quiet_cmd_cc_o_c_soc = CC $@
      cmd_cc_o_c_soc = mkdir -p $(dir $@); $(COMPILE.cc) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(INCLUDES)  $(PIC) $(CCOUT)$@ $<

quiet_cmd_c_o_c_soc = CC $@
      cmd_c_o_c_soc = mkdir -p $(dir $@); $(COMPILE.c) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(INCLUDES) $(PIC) $(CCOUT)$@ $<

define COMPILE_IT_CC_SOC
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_cc_o_c_soc)')
  $(Q) $(cmd_cc_o_c_soc)
endef

define COMPILE_IT_C_SOC
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_c_o_c_soc)')
  $(Q) $(cmd_c_o_c_soc)
endef

$(TARGET_DIR)/%_soc.$(OBJEXT): $(DEV_DIR)/%.c
	$(COMPILE_IT_C_SOC)

$(TARGET_DIR)/%_soc.$(OBJEXT): $(DEV_DIR)/%.cpp
	$(COMPILE_IT_CC_SOC)

# ------------------------------------------------
#  dynamic shardcli
# ----------------------------------------------*/

quiet_cmd_cc_o_c_sd_soc = CC $@
      cmd_cc_o_c_sd_soc = mkdir -p $(dir $@); $(COMPILE.cc) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(DEFOPT)COMPILE_SHARDCLI $(INCLUDES)  $(PIC) $(CCOUT)$@ $<

quiet_cmd_c_o_c_sd_soc = CC $@
      cmd_c_o_c_sd_soc = mkdir -p $(dir $@); $(COMPILE.c) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(DEFOPT)COMPILE_SHARDCLI $(INCLUDES) $(PIC) $(CCOUT)$@ $<

define COMPILE_IT_CC_SD_SOC
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_cc_o_c_sd_soc)')
  $(Q) $(cmd_cc_o_c_sd_soc)
endef

define COMPILE_IT_C_SD_SOC
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_c_o_c_sd_soc)')
  $(Q) $(cmd_c_o_c_sd_soc)
endef

$(TARGET_DIR)/%_sd_soc.$(OBJEXT): $(DEV_DIR)/%.c
	$(COMPILE_IT_C_SD_SOC)

$(TARGET_DIR)/%_sd_soc.$(OBJEXT): $(DEV_DIR)/%.cpp
	$(COMPILE_IT_CC_SD_SOC)

# ------------------------------------------------
#  unix odbc build
# ----------------------------------------------*/

quiet_cmd_cc_o_c_unix = CC $@
      cmd_cc_o_c_unix = mkdir -p $(dir $@); $(COMPILE.cc) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(DEFOPT)ALTIBASE_ODBC $(INCLUDES) $(PIC) $(CCOUT)$@ $<

quiet_cmd_c_o_c_unix = CC $@
      cmd_c_o_c_unix = mkdir -p $(dir $@); $(COMPILE.c) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(DEFOPT)ALTIBASE_ODBC $(INCLUDES) $(PIC) $(CCOUT)$@ $<

define COMPILE_IT_CC_UNIX
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_cc_o_c_unix)')
  $(Q) $(cmd_cc_o_c_unix)
endef

define COMPILE_IT_C_UNIX
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_c_o_c_unix)')
  $(Q) $(cmd_c_o_c_unix)
endef

$(TARGET_DIR)/%_unixodbc.$(OBJEXT): $(DEV_DIR)/%.c
	$(COMPILE_IT_C_UNIX)

# ------------------------------------------------
#  unix odbc64 build  # bug-22936
# ----------------------------------------------*/

quiet_cmd_cc_o_c_unix64 = CC $@
      cmd_cc_o_c_unix64 = mkdir -p $(dir $@); $(COMPILE.cc) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(DEFOPT)ALTIBASE_ODBC $(DEFOPT)BUILD_REAL_64_BIT_MODE $(INCLUDES) $(PIC) $(CCOUT)$@ $<

quiet_cmd_c_o_c_unix64 = CC $@
      cmd_c_o_c_unix64 = mkdir -p $(dir $@); $(COMPILE.c) $(DEFOPT)ACP_CFG_DL_STATIC $(DEFOPT)LIB_BUILD $(DEFOPT)ALTIBASE_ODBC $(DEFOPT)BUILD_REAL_64_BIT_MODE $(INCLUDES) $(PIC) $(CCOUT)$@ $<

define COMPILE_IT_CC_UNIX64
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_cc_o_c_unix64)')
  $(Q) $(cmd_cc_o_c_unix64)
endef

define COMPILE_IT_C_UNIX64
  $(Q) $(if $(quiet),echo ' $($(quiet)cmd_c_o_c_unix64)')
  $(Q) $(cmd_c_o_c_unix64)
endef

$(TARGET_DIR)/%_64.$(OBJEXT): $(DEV_DIR)/%.c
	$(COMPILE_IT_C_UNIX64)

clean:
	-$(RM) core $(OBJS) *.d SunWS_cache .shobj
	-$(RM) $(STAMP_ODBC) $(STAMP_SHARD) $(STAMP_ACS) $(STAMP_ALA)
	-$(RM) $(UL_LIB_TMP)
#	-$(RM) $(ODBCCLI_OBJS)
#	-$(RM) $(ODBCCLI_SHOBJS)
#	-$(RM) $(UNIX_ODBC_OBJS)
#	-$(RM) $(ACSLIB_OBJS)
#	-$(RM) $(ACSLIB_SHOBJS)
	-$(RM) $(TARGET_DIR)/src/ul/ulx/*.$(OBJEXT)
	-$(RM) $(TARGET_DIR)/src/ul/uln/*.$(OBJEXT)
	-$(RM) $(TARGET_DIR)/src/ul/ulu/*.$(OBJEXT)
	-$(RM) $(TARGET_DIR)/src/ul/uls/*.$(OBJEXT)
	-$(RM) $(TARGET_DIR)/src/ul/ulc/*.$(OBJEXT)
	-$(RM) $(TARGET_DIR)/src/ul/ulc/ulcs/*.$(OBJEXT)
	-$(RM) $(TARGET_DIR)/src/ul/ulc/ulco/ulcox/*.$(OBJEXT)
	-$(RM) $(TARGET_DIR)/src/ul/ula/*.$(OBJEXT)
	-$(RM) $(TARGET_DIR)/src/ul/ulsd/*.$(OBJEXT)
	-$(RM) $(ODBCCLI_LIB_PATH)
	-$(RM) $(ODBCCLI_SHLIB_PATH)
	-$(RM) $(UNIX_ODBC_SHLIB_PATH)
	-$(RM) $(UNIX_ODBC64_SHLIB_PATH)
	-$(RM) $(ALA_SHLIB_PATH)
	-$(RM) $(ALA_LIB_PATH)
	-$(RM) $(ACS_LIB_PATH)
	-$(RM) $(ACS_SHLIB_PATH)
	-$(RM) $(SHARDCLI_LIB_PATH)
	-$(RM) $(SHARDCLI_SHLIB_PATH)
	-$(RM) *.lib *.pdb *.exp

-include $(ODBCCLI_OBJS:.$(OBJEXT)=.d)
-include $(ODBCCLI_SHOBJS:.$(OBJEXT)=.d)
-include $(ACS_SHOBJS:.$(OBJEXT)=.d)
-include $(ALA_OBJS:.$(OBJEXT)=.d)
-include $(ALA_SHOBJS:.$(OBJEXT)=.d)

-include $(SHARDCLI_OBJS:.$(OBJEXT)=.d)
-include $(SHARDCLI_SHOBJS:.$(OBJEXT)=.d)

ifeq ($(compile64),1)
-include $(UNIX_ODBC64_OBJS:.$(OBJEXT)=.d)
else
-include $(UNIX_ODBC_OBJS:.$(OBJEXT)=.d)
endif
