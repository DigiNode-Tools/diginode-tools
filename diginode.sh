#!/bin/bash
#
#           Name:  DigiNode Dashboard v26.12.02
#
#        Purpose:  Monitor and manage the status of you DigiByte Node and DigiAsset Node.
#          
#  Compatibility:  Supports x86_86 or arm64 hardware with Raspberry Pi OS, Ubuntu or Debian 64-bit distros.
#                  A Raspberry Pi with at least 8Gb RAM running Raspberry Pi OS Lite 64-bit is recommended.
#
#         Author:  Olly Stedall [ Bluesky: @olly.st ]
#
#        Website:  https://diginode.tools
#
#        Support:  Telegram - https://t.me/DigiNodeTools
#                  Bluesky -  https://bsky.app/profile/diginode.tools
#      
# -----------------------------------------------------------------------------------------------------

#####################################################
##### IMPORTANT INFORMATION #########################
#####################################################

# Please note that this script requires the diginode-setup.sh script to be with it
# in the same folder when it runs. Tne setup script contains functions and variables
# used by this one.
#
# Both DigiNode Setup and Dashboard scripts make use of a settings file
# located at: ~/.digibyte/diginode.settings
#
# It want to make changes to folder locations etc. please edit this file.
# (e.g. To move your DigiByte data folder to an external drive.)
# 
# Note: The default location of the diginode.settings file can be changed at the top of
# the setup script, but this is not recommended.

######################################################
######### VARIABLES ##################################
######################################################

# For better maintainability, we store as much information that can change in variables
# This allows us to make a change in one place that can propagate to all instances of the variable
# These variables should all be GLOBAL variables, written in CAPS
# Local variables will be in lowercase and will exist only within functions

# This variable stores the version number of this release of 'DigiNode Tools'.
# Whenever there is a new release, this number gets updated to match the release number on GitHub.
# The version number should be three numbers seperated by a period
# Do not change this number or the mechanism for installing updates may no longer work.

DGNT_VER_LOCAL=26.12.02
# Last Updated: 2026-12-01

# Convert to a fixed width string of 9 characters to display in the script
DGNT_VER_LOCAL_FW=$(printf "%-9s" "v$DGNT_VER_LOCAL")

# This is the command people will enter to run the install script.
DGNT_SETUP_OFFICIAL_CMD="curl -sSL setup.diginode.tools | bash"

# How long DigiNode Dashboard waits for a DigiByte node to answer, in seconds. A node that is busy (e.g. while syncing)
# can take a while to respond. Rather than appearing frozen, the Dashboard shows that the node is busy and tries again.
DGB_RPC_TIMEOUT=15
DGB_CLI_TIMEOUT="-rpcclienttimeout=$DGB_RPC_TIMEOUT"
# While a node is starting up or busy, the check for whether it is ready yet uses a shorter time limit, so the
# Dashboard keeps refreshing (with a spinner) instead of pausing for the full time limit each time.
DGB_CLI_PROBE_TIMEOUT="-rpcclienttimeout=1"

########################################################
#### UPDATE THESE VALUES FROM DIGINODE SETUP FIRST #####
########################################################

# These colour and text formatting variables are included in both scripts since they are required before diginode-setup.sh is sourced into this one.
# Changes to these variables should be first made in the setup script and then copied here, to help ensure the settings remain identical in both scripts.

# Set these values so we can still run in color
COL_NC='\e[0m' # No Color
COL_LIGHT_GREEN='\e[1;32m'
COL_LIGHT_RED='\e[1;31m'
COL_LIGHT_CYAN='\e[1;96m'
COL_BOLD_WHITE='\e[1;37m'
COL_LIGHT_YEL='\e[1;33m'
TICK="  [${COL_LIGHT_GREEN}✓${COL_NC}]"
CROSS="  [${COL_LIGHT_RED}✗${COL_NC}]"
WARN="  [${COL_LIGHT_RED}!${COL_NC}]"
INFO="  [${COL_BOLD_WHITE}i${COL_NC}]"
SKIP="  [${COL_BOLD_WHITE}-${COL_NC}]"
INDENT="     "
# shellcheck disable=SC2034
DONE="${COL_LIGHT_GREEN} done!${COL_NC}"
OVER="\\r\\033[K"

## Set ANSI code variables for colors and formatting

txtred=$(tput setaf 1) # Red
txtgrn=$(tput setaf 2) # Green
txtylw=$(tput setaf 3) # Yellow
txtblu=$(tput setaf 4) # Blue
txtpur=$(tput setaf 5) # Purple
txtcyn=$(tput setaf 6) # Cyan
txtwht=$(tput setaf 7) # White

txtbred=$(tput setaf 9)  # Bright Red
txtbgrn=$(tput setaf 10) # Bright Green
txtbylw=$(tput setaf 11) # Bright Yellow
txtbblu=$(tput setaf 12) # Bright Blue
txtbpur=$(tput setaf 13) # Bright Purple
txtbcyn=$(tput setaf 14) # Bright Cyan
txtbwht=$(tput setaf 15) # Bright White

txtrst=$(tput sgr0) # Text reset.

# tput setab [1-7] : Set a background colour using ANSI escape
# tput setb [1-7] : Set a background colour
# tput setaf [1-7] : Set a foreground colour using ANSI escape
# tput setf [1-7] : Set a foreground colour

txtbld=$(tput bold) # Set bold mode
# tput dim : turn on half-bright mode
# tput smul : begin underline mode
# tput rmul : exit underline mode
# tput rev : Turn on reverse mode
# tput smso : Enter standout mode (bold on rxvt)
# tput rmso : Exit standout mode

# Dashboard colors
dbcol_bwht="\e[97m"        # Bright White
dbcol_bred="\e[91m"        # Bright Red
dbcol_bylw="\e[93m"        # Bright Yellow
dbcol_bgrn="\e[92m"        # Bright Green
dbcol_bblu="\e[94m"        # Bright Blue
#########
dbcol_bld="\e[1m"          # Bold Text
dbcol_rst="\e[0m"          # Text Reset
#########
dbcol_bld_bwht="\e[1;37m"  # Bold Bright White Text


######## Undocumented Flags. Shhh ########
# These are undocumented flags; 
VERBOSE_MODE=false       # Set this to true to get more verbose feedback. Very useful for debugging.
UNINSTALL=false
LOCATE_DIGIBYTE=false
DISPLAY_HELP=false
EDIT_DGBCONF=false
EDIT_DGNTSET=false
VIEW_DGBLOG=false
VIEW_DGB2LOG=false
VIEW_DGBLOGMN=false
VIEW_DGBLOGTN=false
VIEW_DGBLOGRT=false
VIEW_DGBLOGSN=false
VIEW_WALLETS=false
CREATE_WALLET=false
LOAD_WALLET=false
CHANGE_WALLET=false
DGBCORE_RESTART=false
DGBCORE_STOP=false
DGB2CORE_RESTART=false
DGB2CORE_STOP=false
DGBPEERS=false
DGB2PEERS=false
VIEW_RPC_CREDENTIALS=false
UNKNOWN_FLAG=false
REENABLE_PORT_TEST=false
# Check arguments for the undocumented flags
# --dgndev (-d) will use and install the develop branch of DigiNode Tools (used during development)
for var in "$@"; do
    case "$var" in
        "--uninstall" ) UNINSTALL=true;;
        "--verbose" ) VERBOSE_MODE=true;;
        "--verboseoff" ) VERBOSE_MODE=false;;
        "--locatedgb" ) LOCATE_DIGIBYTE=true;;
        "--help" ) DISPLAY_HELP=true;;
        "-h" ) DISPLAY_HELP=true;;
        "--dgbconf" ) EDIT_DGBCONF=true;;
        "--settings" ) EDIT_DGNTSET=true;;
        "--dgblog" ) VIEW_DGBLOG=true;;
        "--dgb2log" ) VIEW_DGB2LOG=true;;
        "--dgblogmn" ) VIEW_DGBLOGMN=true;;
        "--dgblogtn" ) VIEW_DGBLOGTN=true;;
        "--dgblogrt" ) VIEW_DGBLOGRT=true;;
        "--dgblogsn" ) VIEW_DGBLOGSN=true;;
        "--listwallets" ) VIEW_WALLETS=true;;
        "--createwallet" ) CREATE_WALLET=true;;
#        "--loadwallet" ) LOAD_WALLET=true;;
        "--changewallet" ) CHANGE_WALLET=true;;
        "--dgbrestart" ) DGBCORE_RESTART=true;;
        "--dgbstop" ) DGBCORE_STOP=true;;
        "--dgb2restart" ) DGB2CORE_RESTART=true;;
        "--dgb2stop" ) DGB2CORE_STOP=true;;
        "--dgbpeers" ) DGBPEERS=true;;
        "--dgb2peers" ) DGB2PEERS=true;;
        "--rpc" ) VIEW_RPC_CREDENTIALS=true;;
        "--porttest" ) REENABLE_PORT_TEST=true;;
        # If an unknown flag is used...
        *) UNKNOWN_FLAG=true;;
    esac
done



######################################################
######### FUNCTIONS ##################################
######################################################

# Run a command via a launch flag
flag_commands() {
if [ $UNKNOWN_FLAG = true ] || \
   [ $EDIT_DGBCONF = true ] || \
   [ $EDIT_DGNTSET = true ] || \
   [ $VIEW_DGBLOG = true ] || \
   [ $VIEW_DGB2LOG = true ] || \
   [ $VIEW_DGBLOGMN = true ] || \
   [ $VIEW_DGBLOGTN = true ] || \
   [ $VIEW_DGBLOGRT = true ] || \
   [ $VIEW_DGBLOGSN = true ] || \
   [ $VIEW_WALLETS = true ] || \
   [ $LOAD_WALLET = true ] || \
   [ $CREATE_WALLET = true ] || \
   [ $CHANGE_WALLET = true ] || \
   [ $DGBCORE_RESTART = true ] || \
   [ $DGBCORE_STOP = true ] || \
   [ $DGB2CORE_RESTART = true ] || \
   [ $DGB2CORE_STOP = true ] || \
   [ $DGB2CORE_STOP = true ] || \
   [ $DGBPEERS = true ] || \
   [ $DGB2PEERS = true ] || \
   [ $VIEW_RPC_CREDENTIALS = true ] || \
   [ $REENABLE_PORT_TEST = true ]; then
    printf "\\n"
    get_script_location              # Find which folder this script is running in (in case this is an unnoficial DigiNode)
    import_setup_functions           # Import diginode-setup.sh file because it contains functions we need

    # If this is an unknown flag, warn and quit
    if [ $UNKNOWN_FLAG = true ]; then # 
        printf "%b ERROR: Unrecognised flag used: $var\\n" "${WARN}"
        printf "\\n"
        printf "%b For help, enter:\\n" "${INDENT}"
        printf "\\n"
        printf "%b$ %bdiginode --help%b\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        printf "\\n"
        exit
    fi

    # Work out which DigiByte log file to display based on which chain is in use
    if [ $VIEW_DGBLOG = true ]; then # --dgblog
        diginode_tools_import_settings silent
        query_digibyte_chain
        if [ "$DGB_NETWORK_CURRENT" = "TESTNET" ]; then
            VIEW_DGBLOGTN=true
        elif [ "$DGB_NETWORK_CURRENT" = "REGTEST" ]; then
            VIEW_DGBLOGRT=true
        elif [ "$DGB_NETWORK_CURRENT" = "SIGNET" ]; then
            VIEW_DGBLOGSN=true
        elif [ "$DGB_NETWORK_CURRENT" = "MAINNET" ]; then
            VIEW_DGBLOGMN=true
        fi
    fi

    if [ $EDIT_DGBCONF = true ]; then # --dgbconf
        diginode_tools_import_settings silent
        set_text_editor
        if test -f $DGB_CONF_FILE; then
            exec $TEXTEDITOR $DGB_CONF_FILE
        else
            printf "%bError: digibyte.conf file does not exist\\n\\n" "${INDENT}"
            exit 1
        fi
    elif [ $EDIT_DGNTSET = true ]; then # --settings
        diginode_tools_import_settings silent
        set_text_editor  
        if test -f $DGNT_SETTINGS_FILE ; then
            exec $TEXTEDITOR $DGNT_SETTINGS_FILE 
        else
            printf "%bError: diginode.settings file does not exist\\n\\n" "${INDENT}"
        fi
    elif [ $VIEW_DGBLOGMN = true ]; then # --dgblogmn
        if [ "$DGB_SETTINGS_LOCATION" = "" ]; then
            diginode_tools_import_settings silent
        fi
        if test -f $DGB_SETTINGS_LOCATION/debug.log ; then
            echo "      ====================================="
            echo "         DigiByte Core MAINNET debug.log"
            echo "      ====================================="
            echo ""
            echo "    Displaying the last 50 lines from mainnet log file. Press Ctrl-C to Stop."
            echo ""
            exec tail -n50 -f $DGB_SETTINGS_LOCATION/debug.log
        else
            printf "%bError: DigiByte Core MAINNET log file does not exist\\n\\n" "${INDENT}"
            exit 1
        fi
    elif [ $VIEW_DGBLOGTN = true ] || [ $VIEW_DGB2LOG = true ]; then # --dgblogtn
        if [ "$DGB_SETTINGS_LOCATION" = "" ]; then
            diginode_tools_import_settings silent
        fi
        if test -f $DGB_SETTINGS_LOCATION/$DGB_TESTNET_DIR/debug.log ; then
            echo "      ====================================="
            echo "         DigiByte Core TESTNET debug.log"
            echo "      ====================================="
            echo ""
            echo "    Displaying the last 50 lines from testnet log file. Press Ctrl-C to Stop."
            echo ""
            exec tail -n50 -f $DGB_SETTINGS_LOCATION/$DGB_TESTNET_DIR/debug.log
        else
            printf "%bError: DigiByte Core TESTNET log file does not exist\\n\\n" "${INDENT}"
            exit 1
        fi
    elif [ $VIEW_DGBLOGRT = true ]; then # --dgblogrt
        if [ "$DGB_SETTINGS_LOCATION" = "" ]; then
            diginode_tools_import_settings silent
        fi
        if test -f $DGB_SETTINGS_LOCATION/regtest/debug.log ; then
            echo "      ====================================="
            echo "         DigiByte Core REGTEST debug.log"
            echo "      ====================================="
            echo ""
            echo "    Displaying the last 50 lines from regtest log file. Press Ctrl-C to Stop."
            echo ""
            exec tail -n50 -f $DGB_SETTINGS_LOCATION/regtest/debug.log
        else
            printf "%bError: DigiByte Core REGTEST log file does not exist\\n\\n" "${INDENT}"
            exit 1
        fi
    elif [ $VIEW_DGBLOGSN = true ]; then # --dgblogrt
        if [ "$DGB_SETTINGS_LOCATION" = "" ]; then
            diginode_tools_import_settings silent
        fi
        if test -f $DGB_SETTINGS_LOCATION/signet/debug.log ; then
            echo "      ====================================="
            echo "         DigiByte Core SIGNET debug.log"
            echo "      ====================================="
            echo ""
            echo "    Displaying the last 50 lines from signet log file. Press Ctrl-C to Stop."
            echo ""
            exec tail -n50 -f $DGB_SETTINGS_LOCATION/signet/debug.log
        else
            printf "%bError: DigiByte Core SIGNET log file does not exist\\n\\n" "${INDENT}"
            exit 1
        fi
    elif [ $VIEW_WALLETS = true ]; then # --listwallets
        diginode_tools_import_settings silent
        query_digibyte_chain

        printf "DigiByte $DGB_NETWORK_CURRENT Wallets:\n\n"

        if check_service_active "digibyted"; then

            query_wallets=$($DGB_CLI listwallets 2>/dev/null) 
            wallets=$(echo $query_wallets | jq -r '.[]')

            if [ "$query_wallets" = "" ]; then
                echo "- ERROR: DigiByte $DGB_NETWORK_CURRENT node is currently starting up. Please try again in a minute."
            elif [ -z "$wallets" ] && ! grep -q '""' <<< "$query_wallets"; then
                echo "- No wallets loaded."
            else
                # Collect wallet information
                wallet_info_list=()
                while IFS= read -r wallet; do
                    if [ "$wallet" == "" ]; then
                        wallet_display_name="Default Wallet"
                        wallet_info=$($DGB_CLI -rpcwallet="" getwalletinfo 2>/dev/null)
                    else
                        wallet_display_name="$wallet"
                        wallet_info=$($DGB_CLI -rpcwallet="$wallet" getwalletinfo 2>/dev/null)
                    fi

                    if [ $? -ne 0 ]; then
                        wallet_info_list+=("$wallet_display_name: Error retrieving wallet info")
                        continue
                    fi

                    balance=$(echo $wallet_info | jq -r '.balance')

                    if [ -z "$balance" ] || [ "$balance" = "0" ]; then
                        balance="0.00000000"
                    fi

                    wallet_info_list+=("- \"$wallet_display_name\"   :   $balance DGB")
                done <<< "$wallets"

                # Find the maximum length of wallet names
                max_length=0
                for info in "${wallet_info_list[@]}"; do
                    wallet_name=$(echo "$info" | cut -d':' -f1)
                    if [ ${#wallet_name} -gt $max_length ]; then
                        max_length=${#wallet_name}
                    fi
                done

                # Print the wallet information with right-aligned balances
                for info in "${wallet_info_list[@]}"; do
                    wallet_name=$(echo "$info" | cut -d':' -f1)
                    balance=$(echo "$info" | cut -d':' -f2)
                    printf "%-${max_length}s: %s\n" "$wallet_name" "$balance"
                done
            fi
            printf "\n"
        else
            printf "ERROR: DigiByte $DGB_NETWORK_CURRENT Node is not running.\n"
            printf "\n"
        fi

        if [ "$DGB_DUAL_NODE" = "YES" ]; then

            printf "DigiByte TESTNET Wallets:\n\n"
        
            if check_service_active "digibyted-testnet"; then

                query_wallets=$($DGB_CLI -testnet listwallets 2>/dev/null) 
                wallets=$(echo $query_wallets | jq -r '.[]')

                if [ "$query_wallets" = "" ]; then
                    echo "- ERROR: DigiByte TESTNET node is currently starting up. Please try again in a minute."
                elif [ -z "$wallets" ] && ! grep -q '""' <<< "$query_wallets"; then
                    echo "- No wallets loaded."
                else
                    # Collect wallet information
                    wallet_info_list=()
                    while IFS= read -r wallet; do
                        if [ "$wallet" == "" ]; then
                            wallet_display_name="Default Wallet"
                            wallet_info=$($DGB_CLI -testnet -rpcwallet="" getwalletinfo 2>/dev/null)
                        else
                            wallet_display_name="$wallet"
                            wallet_info=$($DGB_CLI -testnet -rpcwallet="$wallet" getwalletinfo 2>/dev/null)
                        fi

                        if [ $? -ne 0 ]; then
                            wallet_info_list+=("$wallet_display_name: Error retrieving wallet info")
                            continue
                        fi

                        balance=$(echo $wallet_info | jq -r '.balance')

                        if [ -z "$balance" ] || [ "$balance" = "0" ]; then
                            balance="0.00000000"
                        fi

                        wallet_info_list+=("- \"$wallet_display_name\"   :   $balance DGB")
                    done <<< "$wallets"

                    # Find the maximum length of wallet names
                    max_length=0
                    for info in "${wallet_info_list[@]}"; do
                        wallet_name=$(echo "$info" | cut -d':' -f1)
                        if [ ${#wallet_name} -gt $max_length ]; then
                            max_length=${#wallet_name}
                        fi
                    done

                    # Print the wallet information with right-aligned balances
                    for info in "${wallet_info_list[@]}"; do
                        wallet_name=$(echo "$info" | cut -d':' -f1)
                        balance=$(echo "$info" | cut -d':' -f2)
                        printf "%-${max_length}s: %s\n" "$wallet_name" "$balance"
                    done
                fi
                printf "\n"
            else
                printf "ERROR: DigiByte TESTNET Node is not running.\n"
                printf "\n"
            fi

        fi

        exit

    elif [ $CREATE_WALLET = true ]; then # --createwallet
        diginode_tools_import_settings silent
        query_digibyte_chain

        # create ~/.digibyte folder if it does not exist
        if [ ! -d "$DGNT_SETTINGS_LOCATION" ]; then
            str="Creating ~/.digibyte folder..."
            printf "\\n%b %s" "${INFO}" "${str}"
            sudo -u $USER_ACCOUNT mkdir $DGNT_SETTINGS_LOCATION
        fi

        # create ~/.digibyte/wallets folder if it does not exist
        if [ ! -d "$DGNT_SETTINGS_LOCATION/wallets" ]; then
            str="Creating ~/.digibyte/wallets folder..."
            printf "\\n%b %s" "${INFO}" "${str}"
            sudo -u $USER_ACCOUNT mkdir $DGNT_SETTINGS_LOCATION/wallets
        fi

        # Are we running a dual node and is the secondary testnet node?
        if [ "$DGB_DUAL_NODE" = "YES" ] && check_service_active "digibyted-testnet"; then
            is_secondary_node_running="yes"
            secondary_node="TESTNET"
        else
            is_secondary_node_running="no"
            secondary_node="TESTNET"
        fi

        # Is the primary node running and what type is it?
        if check_service_active "digibyted"; then
            is_primary_node_running="yes"
            primary_node=$DGB_NETWORK_CURRENT
        else
            is_primary_node_running="no"
            secondary_node=$DGB_NETWORK_CURRENT
        fi

        # If two nodes are running ask the user which they want to create a wallet for
        if [ "$is_secondary_node_running" = "yes" ] && [ "$is_secondary_node_running" = "yes" ]; then
            echo "dual node"
        fi

        if check_service_active "digibyted"; then
            wallets=$($DGB_CLI listwallets | jq -r '.[]')

            printf "DigiByte $DGB_NETWORK_CURRENT Wallets:\n\n"

            if [ -z "$wallets" ]; then
                echo "- No wallets loaded."
            else
                # Collect wallet information
                wallet_info_list=()
                while IFS= read -r wallet; do
                    if [ "$wallet" == "" ]; then
                        wallet_display_name="Default Wallet"
                        wallet_info=$($DGB_CLI -rpcwallet="" getwalletinfo 2>/dev/null)
                    else
                        wallet_display_name="$wallet"
                        wallet_info=$($DGB_CLI -rpcwallet="$wallet" getwalletinfo 2>/dev/null)
                    fi

                    if [ $? -ne 0 ]; then
                        wallet_info_list+=("$wallet_display_name: Error retrieving wallet info")
                        continue
                    fi

                    balance=$(echo $wallet_info | jq -r '.balance')

                    if [ -z "$balance" ] || [ "$balance" = "0" ]; then
                        balance="0.00000000"
                    fi

                    wallet_info_list+=("- \"$wallet_display_name\"   :   $balance DGB")
                done <<< "$wallets"

                # Find the maximum length of wallet names
                max_length=0
                for info in "${wallet_info_list[@]}"; do
                    wallet_name=$(echo "$info" | cut -d':' -f1)
                    if [ ${#wallet_name} -gt $max_length ]; then
                        max_length=${#wallet_name}
                    fi
                done

                # Print the wallet information with right-aligned balances
                for info in "${wallet_info_list[@]}"; do
                    wallet_name=$(echo "$info" | cut -d':' -f1)
                    balance=$(echo "$info" | cut -d':' -f2)
                    printf "%-${max_length}s: %s\n" "$wallet_name" "$balance"
                done
            fi
            printf "\n"
        else
            printf "ERROR: DigiByte Node is not running.\n"
            printf "\n"
        fi

        if [ "$DGB_DUAL_NODE" = "YES" ]; then
        
            if check_service_active "digibyted-testnet"; then
                wallets=$($DGB_CLI -testnet listwallets | jq -r '.[]')

                printf "DigiByte TESTNET Wallets:\n\n"

                if [ -z "$wallets" ]; then
                    echo "- No wallets loaded."
                else
                    # Collect wallet information
                    wallet_info_list=()
                    while IFS= read -r wallet; do
                        if [ "$wallet" == "" ]; then
                            wallet_display_name="Default Wallet"
                            wallet_info=$($DGB_CLI -testnet -rpcwallet="" getwalletinfo 2>/dev/null)
                        else
                            wallet_display_name="$wallet"
                            wallet_info=$($DGB_CLI -testnet -rpcwallet="$wallet" getwalletinfo 2>/dev/null)
                        fi

                        if [ $? -ne 0 ]; then
                            wallet_info_list+=("$wallet_display_name: Error retrieving wallet info")
                            continue
                        fi

                        balance=$(echo $wallet_info | jq -r '.balance')

                        if [ -z "$balance" ] || [ "$balance" = "0" ]; then
                            balance="0.00000000"
                        fi

                        wallet_info_list+=("- \"$wallet_display_name\"   :   $balance DGB")
                    done <<< "$wallets"

                    # Find the maximum length of wallet names
                    max_length=0
                    for info in "${wallet_info_list[@]}"; do
                        wallet_name=$(echo "$info" | cut -d':' -f1)
                        if [ ${#wallet_name} -gt $max_length ]; then
                            max_length=${#wallet_name}
                        fi
                    done

                    # Print the wallet information with right-aligned balances
                    for info in "${wallet_info_list[@]}"; do
                        wallet_name=$(echo "$info" | cut -d':' -f1)
                        balance=$(echo "$info" | cut -d':' -f2)
                        printf "%-${max_length}s: %s\n" "$wallet_name" "$balance"
                    done
                fi
                printf "\n"
            else
                printf "ERROR: DigiByte TESTNET Node is not running.\n"
                printf "\n"
            fi

        fi

        exit

# banana

    elif [ $LOAD_WALLET = true ]; then # --loadwallet
        diginode_tools_import_settings silent
        query_digibyte_chain

        if check_service_active "digibyted"; then
            loaded_wallets=$($DGB_CLI listwallets | jq -r '.[]')

            # Search for wallet.dat files
            wallet_paths=()
            wallet_names=()
            already_loaded_names=()

            # Add old default wallet if it exists
            if [ -f ~/.digibyte/wallet.dat ]; then
                if grep -q '^$' <<< "$loaded_wallets"; then
                    already_loaded_names+=("Default Wallet")
                else
                    wallet_paths+=("~/.digibyte/wallet.dat")
                    wallet_names+=("Default Wallet")
                fi
            fi

            # Add default wallet 2 if it exists
            if [ -f ~/.digibyte/wallets/wallet.dat ]; then
                if grep -q '^$' <<< "$loaded_wallets"; then
                    already_loaded_names+=("Default Wallet 2")
                else
                    wallet_paths+=("~/.digibyte/wallets/wallet.dat")
                    wallet_names+=("Default Wallet 2")
                fi
            fi

            # Search in ~/.digibyte/wallets subdirectories
            for wallet in ~/.digibyte/wallets/*/wallet.dat; do
                if [ -f "$wallet" ]; then
                    wallet_name=$(basename "$(dirname "$wallet")")
                    if grep -q "^$wallet_name$" <<< "$loaded_wallets"; then
                        already_loaded_names+=("$wallet_name")
                    else
                        wallet_paths+=("$wallet")
                        wallet_names+=("$wallet_name")
                    fi
                fi
            done

            # Check if all wallets are already loaded
            if [ ${#wallet_paths[@]} -eq 0 ]; then
                echo "All discovered wallets are already loaded:"
                for loaded_wallet in "${already_loaded_names[@]}"; do
                    echo "- $loaded_wallet"
                done
                exit 0
            fi

            # Add option to load all wallets if there are two or more unloaded wallets
            if [ ${#wallet_paths[@]} -gt 1 ]; then
                wallet_names+=("ALL WALLETS")
                wallet_paths+=("")
            fi

            # Create menu options
            menu_options=()
            for i in "${!wallet_names[@]}"; do
                menu_options+=($((i+1)) "${wallet_names[i]}")
            done

            # Create the message for already loaded wallets
            loaded_wallets_msg="Please select a wallet to load:"
            if [ ${#already_loaded_names[@]} -gt 0 ]; then
                loaded_wallets_msg="These wallets are already loaded:\n"
                for loaded_wallet in "${already_loaded_names[@]}"; do
                    loaded_wallets_msg+="- $loaded_wallet\n"
                done
                loaded_wallets_msg+="\nPlease select a wallet to load:"
            fi

            # Determine dialog box height
            dialog_height=$(( ${#wallet_names[@]} + ${#already_loaded_names[@]} + 10 ))

            # Display dialog menu
            choice=$(dialog --clear --backtitle "Wallet Selection" \
                            --title "Choose a wallet to load" \
                            --menu "$loaded_wallets_msg" $dialog_height 50 ${#menu_options[@]} \
                            "${menu_options[@]}" 2>&1 >/dev/tty)

            clear

            # Exit if Cancel is chosen
            if [ -z "$choice" ]; then
                echo "No wallet selected. Exiting."
                exit 0
            fi

            # Get the chosen wallet path
            chosen_wallet_path="${wallet_paths[$((choice-1))]}"
            chosen_wallet_name="${wallet_names[$((choice-1))]}"

            if [ "$chosen_wallet_name" == "ALL WALLETS" ]; then
                echo "Loading all wallets..."
                for i in "${!wallet_paths[@]}"; do
                    if [ "${wallet_paths[i]}" == "" ]; then
                        continue
                    fi
                    wallet_to_load="${wallet_names[i]}"
                    if [ "$wallet_to_load" == "Default Wallet" ]; then
                        wallet_to_load=""
                    fi
                    load_result=$($DGB_CLI loadwallet "$wallet_to_load" 2>&1)
                    if [[ $load_result == *"error code:"* ]]; then
                        echo "Error loading wallet: ${wallet_names[i]} - $load_result"
                    else
                        echo "Wallet loaded successfully: ${wallet_names[i]}"
                    fi
                done
                $DGB_CLI listwallets
            else
                echo "Loading wallet: $chosen_wallet_name"
                if [ "$chosen_wallet_name" == "Default Wallet" ]; then
                    load_result=$($DGB_CLI loadwallet "" 2>&1)
                else
                    load_result=$($DGB_CLI loadwallet "$chosen_wallet_name" 2>&1)
                fi
                if [[ $load_result == *"error code:"* ]]; then
                    echo "Error loading wallet: $load_result"
                else
                    echo "Wallet loaded successfully."
                    $DGB_CLI listwallets
                fi
            fi
        else
            echo "ERROR: DigiByte Node is not running."
        fi


        exit
    elif [ $DGBCORE_RESTART = true ]; then # --dgbrestart
        local str="Restarting digibyted service"
        printf "%b %s..." "${INFO}" "${str}"
        # If systemctl exists,
        if $(command -v systemctl >/dev/null 2>&1); then
            # Clear any failed state first, or systemd refuses to start a node that crashed several times in a row
            sudo systemctl reset-failed digibyted &> /dev/null
            sudo systemctl restart digibyted &> /dev/null
        else
            # Otherwise, fall back to the service command
            sudo service digibyted restart &> /dev/null
        fi
        # DigiNode Setup will start this node again if it isn't running (see ensure_dgb_nodes_running)
        diginode_tools_import_settings silent
        rm -f $DGB_SETTINGS_LOCATION/.digibyted-stopped-by-user
        printf "%b%b %s...\\n\\n" "${OVER}" "${TICK}" "${str}"
        exit
     elif [ $DGBCORE_STOP = true ]; then # --stopdgb
        local str="Stopping digibyted service"
        printf "%b %s..." "${INFO}" "${str}"
        # If systemctl exists,
        if $(command -v systemctl >/dev/null 2>&1); then
            sudo systemctl stop digibyted &> /dev/null
        else
            # Otherwise, fall back to the service command
            sudo service digibyted stop &> /dev/null
        fi
        # Remember the user stopped it, so DigiNode Setup doesn't start it again (see ensure_dgb_nodes_running)
        diginode_tools_import_settings silent
        touch $DGB_SETTINGS_LOCATION/.digibyted-stopped-by-user
        printf "%b%b %s...\\n\\n" "${OVER}" "${TICK}" "${str}"
        exit
    elif [ $DGB2CORE_RESTART = true ]; then # --dgbrestart
        diginode_tools_import_settings silent
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
            local str="Restarting digibyted-testnet service"
            printf "%b %s..." "${INFO}" "${str}"
            # If systemctl exists,
            if $(command -v systemctl >/dev/null 2>&1); then
                # Clear any failed state first, or systemd refuses to start a node that crashed several times in a row
                sudo systemctl reset-failed digibyted-testnet &> /dev/null
                sudo systemctl restart digibyted-testnet &> /dev/null
            else
                # Otherwise, fall back to the service command
                sudo service digibyted-testnet restart &> /dev/null
            fi
            rm -f $DGB_SETTINGS_LOCATION/.digibyted-testnet-stopped-by-user
            printf "%b%b %s...\\n\\n" "${OVER}" "${TICK}" "${str}"
        else
            printf "%bError: DigiByte Dual Node not installed.\\n\\n" "${INDENT}"
        fi
        exit
     elif [ $DGB2CORE_STOP = true ]; then # --stopdgb
        diginode_tools_import_settings silent
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
            local str="Stopping digibyted-testnet service"
            printf "%b %s..." "${INFO}" "${str}"
            # If systemctl exists,
            if $(command -v systemctl >/dev/null 2>&1); then
                sudo systemctl stop digibyted-testnet &> /dev/null
            else
                # Otherwise, fall back to the service command
                sudo service digibyted-testnet stop &> /dev/null
            fi
            touch $DGB_SETTINGS_LOCATION/.digibyted-testnet-stopped-by-user
            printf "%b%b %s...\\n\\n" "${OVER}" "${TICK}" "${str}"
        else
            printf "%bError: DigiByte Dual Node not installed.\\n\\n" "${INDENT}"
        fi
        exit
    elif [ $DGBPEERS = true ]; then # --dgbpeers
        diginode_tools_import_settings silent
        query_digibyte_chain
        if check_service_active "digibyted"; then
            printf "DigiByte $DGB_NETWORK_CURRENT Peers:\\n\\n"

            #store peers
            mainnetpeers=$($DGB_CLI getpeerinfo 2>/dev/null)
            if [ "$mainnetpeers" = "" ]; then
                echo "- ERROR: DigiByte $DGB_NETWORK_CURRENT node is currently starting up. Please try again in a minute."
                printf "\\n"
                exit 1
            fi

            printf "IP4 Peers:\\n"

            ip4peers=$(echo $mainnetpeers | jq -r '.[] | {ip: .addr} | select(.ip | test("^[0-9]") and (test("\\.onion$") | not)) | .ip' | sort)
            if [ -z "$ip4peers" ]; then
                echo "none"
            else
                echo "$ip4peers"
            fi
            printf "\\n"
            printf "IP6 Peers:\\n"
            ip6peers=$(echo $mainnetpeers | jq -r '.[] | {ip: .addr, port: .port} | "\(.ip):\(.port)"' | sed 's/:null$//'  | grep --color=never -E '^\[' | sort)
            if [ -z "$ip6peers" ]; then
                echo "none"
            else
                echo "$ip6peers"
            fi
            printf "\\n"
            printf "Onion Peers:\\n"
            onionpeers=$(echo $mainnetpeers | jq -r '.[].addr' | awk -F ':' '$1 ~ /\.onion$/ {print $0}' | sort)
            if [ -z "$onionpeers" ]; then
                echo "none"
            else
                echo "$onionpeers"
            fi
            printf "\\n"
            exit
        else
            printf "%b %bERROR: DigiByte $DGB_NETWORK_CURRENT Node is not running.%b\\n" "${INFO}" "${COL_LIGHT_RED}" "${COL_NC}"
            printf "\\n"
            exit 1
        fi
    elif [ $DGB2PEERS = true ]; then # --dgb2peers
        diginode_tools_import_settings silent
        if check_service_active "digibyted-testnet"; then
            printf "DigiByte TESTNET Node Peers:\\n\\n"

            #store peers
            testnetpeers=$($DGB_CLI -testnet getpeerinfo 2>/dev/null)
            if [ "$testnetpeers" = "" ]; then
                echo "- ERROR: DigiByte TESTNET node is currently starting up. Please try again in a minute."
                printf "\\n"
                exit 1
            fi

            printf "IP4 Peers:\\n"

            ip4peers=$(echo $testnetpeers | jq -r '.[] | {ip: .addr} | select(.ip | test("^[0-9]+\\.") and (test("\\.onion$") | not)) | .ip' | sort)
            if [ -z "$ip4peers" ]; then
                echo "none"
            else
                echo "$ip4peers"
            fi
            printf "\\n"
            printf "IP6 Peers:\\n"
            ip6peers=$(echo $testnetpeers | jq -r '.[] | {ip: .addr, port: .port} | "\(.ip):\(.port)"' | sed 's/:null$//'  | grep --color=never -E '^\[' | sort)
            if [ -z "$ip6peers" ]; then
                echo "none"
            else
                echo "$ip6peers"
            fi
            printf "\\n"
            printf "Onion Peers:\\n"
            onionpeers=$(echo $testnetpeers | jq -r '.[].addr' | awk -F ':' '$1 ~ /\.onion$/ {print $0}' | sort)
            if [ -z "$onionpeers" ]; then
                echo "none"
            else
                echo "$onionpeers"
            fi
            printf "\\n"
            exit
        else
            printf "%b %bERROR: DigiByte TESTNET Node is not running.%b\\n" "${INFO}" "${COL_LIGHT_RED}" "${COL_NC}"
            printf "\\n"
            exit 1
        fi
    elif [ $VIEW_RPC_CREDENTIALS = true ]; then # --rpc
        diginode_tools_import_settings silent
        scrape_digibyte_conf
        query_digibyte_chain
        query_digibyte_rpc
        printf "DigiByte Core RPC Credentials:\\n\\n"
        printf "      RPC User: $RPC_USER\\n\\n"
        printf "  RPC Password: $RPC_PASSWORD\\n\\n"
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
        printf "     RPC Ports: $RPC_PORT (%s)   $RPC2_PORT (Testnet)\\n\\n" "$(echo "${DGB_NETWORK_CURRENT,,}" | sed 's/./\U&/1')"
        else
        printf "     RPC Ports: $RPC_PORT (%s)\\n\\n" "$(echo "${DGB_NETWORK_CURRENT,,}" | sed 's/./\U&/1')"
        fi
        exit
    elif [ $REENABLE_PORT_TEST = true ]; then # --porttest
        diginode_tools_import_settings silent

        printf "%b Re-enabling DigiByte Core MAINNET Port Test...\n" "${INFO}"
        DGB_MAINNET_PORT_TEST_ENABLED="YES"
        sed -i -e "/^DGB_MAINNET_PORT_TEST_ENABLED=/s|.*|DGB_MAINNET_PORT_TEST_ENABLED=\"$DGB_MAINNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
        DGB_MAINNET_PORT_FWD_STATUS=""
        sed -i -e "/^DGB_MAINNET_PORT_FWD_STATUS=/s|.*|DGB_MAINNET_PORT_FWD_STATUS=\"$DGB_MAINNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
        DGB_MAINNET_PORT_TEST_PASS_DATE=""
        sed -i -e "/^DGB_MAINNET_PORT_TEST_PASS_DATE=/s|.*|DGB_MAINNET_PORT_TEST_PASS_DATE=\"$DGB_MAINNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
        DGB_MAINNET_PORT_TEST_EXTERNAL_IP=""
        sed -i -e "/^DGB_MAINNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_MAINNET_PORT_TEST_EXTERNAL_IP=\"$DGB_MAINNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
        DGB_MAINNET_PORT_NUMBER_SAVED=""
        sed -i -e "/^DGB_MAINNET_PORT_NUMBER_SAVED=/s|.*|DGB_MAINNET_PORT_NUMBER_SAVED=\"$DGB_MAINNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE
        
        printf "%b Re-enabling DigiByte Core TESTNET Port Test...\n" "${INFO}"
        DGB_TESTNET_PORT_TEST_ENABLED="YES"
        sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
        DGB_TESTNET_PORT_FWD_STATUS=""
        sed -i -e "/^DGB_TESTNET_PORT_FWD_STATUS=/s|.*|DGB_TESTNET_PORT_FWD_STATUS=\"$DGB_TESTNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
        DGB_TESTNET_PORT_TEST_PASS_DATE=""
        sed -i -e "/^DGB_TESTNET_PORT_TEST_PASS_DATE=/s|.*|DGB_TESTNET_PORT_TEST_PASS_DATE=\"$DGB_TESTNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
        DGB_TESTNET_PORT_TEST_EXTERNAL_IP=""
        sed -i -e "/^DGB_TESTNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_TESTNET_PORT_TEST_EXTERNAL_IP=\"$DGB_TESTNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
        DGB_TESTNET_PORT_NUMBER_SAVED=""
        sed -i -e "/^DGB_TESTNET_PORT_NUMBER_SAVED=/s|.*|DGB_TESTNET_PORT_NUMBER_SAVED=\"$DGB_TESTNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

        printf "%b Re-enabling IPFS Port Test...\n" "${INFO}"
        IPFS_PORT_TEST_ENABLED="YES"
        sed -i -e "/^IPFS_PORT_TEST_ENABLED=/s|.*|IPFS_PORT_TEST_ENABLED=\"$IPFS_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
        IPFS_PORT_FWD_STATUS=""
        sed -i -e "/^IPFS_PORT_FWD_STATUS=/s|.*|IPFS_PORT_FWD_STATUS=\"$IPFS_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
        IPFS_PORT_TEST_PASS_DATE=""
        sed -i -e "/^IPFS_PORT_TEST_PASS_DATE=/s|.*|IPFS_PORT_TEST_PASS_DATE=\"$IPFS_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
        IPFS_PORT_TEST_EXTERNAL_IP=""
        sed -i -e "/^IPFS_PORT_TEST_EXTERNAL_IP=/s|.*|IPFS_PORT_TEST_EXTERNAL_IP=\"$IPFS_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
        IPFS_PORT_NUMBER_SAVED=""
        sed -i -e "/^IPFS_PORT_NUMBER_SAVED=/s|.*|IPFS_PORT_NUMBER_SAVED=\"$IPFS_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

        sleep 2

    fi



fi 

}

# Display DigiNode Setup help screen if the --help or -h flags was used
display_help() {
    if [ "$DISPLAY_HELP" = true ]; then
        echo ""
        get_script_location                     # Find which folder this script is running in (in case this is an unnoficial DigiNode)
        import_setup_functions                  # Import diginode-setup.sh file because it contains functions we need
        diginode_tools_import_settings silent
        query_digibyte_chain

        # Is Dual Node detected?
        if [ -f "$DGB2_SYSTEMD_SERVICE_FILE" ] || [ -f "$DGB2_UPSTART_SERVICE_FILE" ]; then
          DGB_DUAL_NODE="YES"
        else
          DGB_DUAL_NODE="NO"
        fi

        echo ""
        echo "  ╔════════════════════════════════════════════════════════╗"
        echo "  ║                                                        ║"
        echo "  ║            ${txtbld}D I G I N O D E   C L I${txtrst}   $DGNT_VER_LOCAL_FW         ║"
        echo "  ║                                                        ║"
        echo "  ║       Manage your DigiNode from the Command Line       ║"
        echo "  ║                                                        ║"
        echo "  ╚════════════════════════════════════════════════════════╝" 
        echo ""     
        printf "%b%b--help%b or %b-h%b   - Display this help screen.\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}" "${COL_BOLD_WHITE}" "${COL_NC}"
        printf "%b%b--verbose%b      - Enable verbose mode in DigiNode Dashboard.\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        printf "\\n"
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
            printf "%b%b--dgbrestart%b   - Restart primary DigiByte Node ($DGB_NETWORK_CURRENT).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "%b%b--dgbstop%b      - Stop primary DigiByte Node ($DGB_NETWORK_CURRENT).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "%b%b--dgbpeers%b     - List peers for primary DigiByte Node ($DGB_NETWORK_CURRENT).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        else
            printf "%b%b--dgbrestart%b   - Restart DigiByte Node ($DGB_NETWORK_CURRENT).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "%b%b--dgbstop%b      - Stop DigiByte Node ($DGB_NETWORK_CURRENT).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "%b%b--dgbpeers%b     - List peers for DigiByte Node ($DGB_NETWORK_CURRENT).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        fi
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
            printf "%b%b--dgb2restart%b  - Restart secondary DigiByte Node (TESTNET).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "%b%b--dgb2stop%b     - Stop secondary DigiByte Node (TESTNET).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "%b%b--dgb2peers%b    - List peers for secondary DigiByte Node (TESTNET).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        fi
        printf "\\n"
        printf "%b%b--listwallets%b  - View currently loaded DigiByte wallets.\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
 #       printf "%b%b--loadwallet%b   - Load DigiByte wallet.\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        printf "\\n"
        printf "%b%b--dgbconf%b      - Edit digibyte.conf file.\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        printf "%b%b--settings%b     - Edit diginode.settings file.\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        printf "%b%b--rpc%b          - View DigiByte Core RPC credentials.\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        printf "%b%b--porttest%b     - Re-enable the port tests.\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        printf "\\n"

        if [ "$DGB_DUAL_NODE" = "YES" ]; then
            printf "%b%b--dgblog%b       - View log file for primary DigiByte Node ($DGB_NETWORK_CURRENT).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        else
            printf "%b%b--dgblog%b       - View log file for DigiByte Node ($DGB_NETWORK_CURRENT).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        fi
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
            printf "%b%b--dgb2log%b      - View log file for secondary DigiByte Node (TESTNET).\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
        fi
        printf "%b                 (Note: You can also view each log file using: --dgblogmn (Mainnet),\\n" "${INDENT}"
        printf "%b                 --dgblogtn (Testnet), --dgblogrt (Regtest) & --dgblogsn (Signet).)\\n" "${INDENT}"
        printf "\\n"
        printf "   Usage: %bdiginode --flag%b   (Replace --flag with the desired flag.)\\n" "${COL_BOLD_WHITE}" "${COL_NC}"
        printf "\\n"
        exit
    fi
}

# Find where this script is running from, so we can make sure the diginode-setup.sh script is with it
get_script_location() {
  SOURCE="${BASH_SOURCE[0]}"
  while [ -h "$SOURCE" ]; do # resolve $SOURCE until the file is no longer a symlink
    DIR="$( cd -P "$( dirname "$SOURCE" )" >/dev/null 2>&1 && pwd )"
    SOURCE="$(readlink "$SOURCE")"
    [[ $SOURCE != /* ]] && SOURCE="$DIR/$SOURCE" # if $SOURCE was a relative symlink, we need to resolve it relative to the path where the symlink file was located
  done
  DGNT_LOCATION_NOW="$( cd -P "$( dirname "$SOURCE" )" >/dev/null 2>&1 && pwd )"
  DGNT_SETUP_SCRIPT_NOW=$DGNT_LOCATION_NOW/diginode-setup.sh

  if [ "$VERBOSE_MODE" = true ]; then
    printf "%b Monitor Script Location: $DGNT_LOCATION_NOW\\n" "${INFO}"
    printf "%b Setup Script Location (presumed): $DGNT_SETUP_SCRIPT_NOW\\n" "${INFO}"
  fi
}

# PULL IN THE CONTENTS OF THE SETUP SCRIPT BECAUSE IT HAS FUNCTIONS WE WANT TO USE
import_setup_functions() {
    # BEFORE INPORTING THE FUNCTIONS FROM diginode-setup.sh, SET VARIABLE SO IT DOESN'T ACTUAL RUN THE SETUP SCRIPT
    RUN_SETUP="NO"
    # If the setup file exists,
    if [[ -f "$DGNT_SETUP_SCRIPT_NOW" ]]; then
        # source it
        if [ $VERBOSE_MODE = true ]; then
          printf "%b Importing functions from diginode-setup.sh\\n" "${TICK}"
          printf "\\n"
        fi
        source "$DGNT_SETUP_SCRIPT_NOW"

        # Set run location to local (this script cannot be run remotely). This variable is used when checking if the diginode.settings file needs updating.
        DGNT_RUN_LOCATION="local"

    # Otherwise,
    else
        printf "\\n"
        printf "%b %bERROR: diginode-setup.sh file not found.%b\\n" "${WARN}" "${COL_LIGHT_RED}" "${COL_NC}"
        printf "\\n"
        printf "%b The diginode-setup.sh file is required to continue.\\n" "${INDENT}"
        printf "%b It contains functions we need to run the DigiNode Dashboard.\\n" "${INDENT}"
        printf "\\n"
        printf "%b If you have not already setup your DigiNode, please use\\n" "${INDENT}"
        printf "%b the official DigiNode Setup script:\\n" "${INDENT}"
        printf "\\n"
        printf "%b   $DGNT_SETUP_OFFICIAL_CMD\\n" "${INDENT}"
        printf "\\n"
        printf "%b Alternatively, to use 'DigiNode Dashboard' with your existing\\n" "${INDENT}"
        printf "%b DigiByte node, clone the official repo to your home folder:\\n" "${INDENT}"
        printf "\\n"
        printf "%b   cd ~ \\n" "${INDENT}"
        printf "%b   git clone https://github.com/DigiNode-Tools/diginode-tools/ \\n" "${INDENT}"
        printf "%b   chmod +x ~/diginode-tools/diginode.sh \\n" "${INDENT}"
        printf "\\n"
        printf "%b To run it:\\n" "${INDENT}"
        printf "\\n"
        printf "%b   ~/diginode-tools/diginode.sh\\n" "${INDENT}"
        printf "\\n"
        exit 1
    fi
}

# A simple function that clears the sreen and displays the Dashboard title in a box
dashboard_title_box() {
    clear -x
    tput civis
    tput smcup
    echo ""
    echo "  ╔════════════════════════════════════════════════════════╗"
    echo "  ║                                                        ║"
    echo "  ║       ${txtbld}D I G I N O D E   D A S H B O A R D${txtrst}   $DGNT_VER_LOCAL_FW  ║"
    echo "  ║                                                        ║"
    echo "  ║         Monitor your DigiByte & DigiAsset Node         ║"
    echo "  ║                                                        ║"
    echo "  ╚════════════════════════════════════════════════════════╝" 
    echo ""
}

# Show a disclaimer text during testing phase
digimon_disclaimer() {
    printf "%b %bWARNING: This script is currently in public beta.%b\\n" "${WARN}" "${COL_LIGHT_RED}" "${COL_NC}"
    printf "%b Please join the Telegram support group to report any bugs and share feedback.\\n" "${INDENT}"
    printf "\\n"
    read -n 1 -s -r -p "   < Press Ctrl-C to quit, or any other key to Continue. >"
    printf "\\n\\n"
}


# This script will prompt the user to locate DigiByte core, or install it
locate_digibyte_node() {

        printf "\\n"
        printf "%b Please choose from the options below:\\n" "${INDENT}"
        printf "\\n"
        printf "%b 1. ${txtbld}Locate your existing DigiByte Node${txtrst}\\n" "${INDENT}"
        printf "%b    This will prompt you for the absolute path of your existing DigiByte Core\\n" "${INDENT}"
        printf "%b    installation folder.\\n" "${INDENT}"
        printf "\\n"
        printf "%b 2. ${txtbld}Setup a NEW DigiByte Node${txtrst}\\n" "${INDENT}"
        printf "%b    If you don't already have a DigiByte Node installed, this will launch\\n" "${INDENT}"
        printf "%b    DigiNode Setup so you can install one.\\n" "${INDENT}"
        printf "\\n"
        printf "%b 3. ${txtbld}Skip locating an existing DigiByte Node${txtrst}\\n" "${INDENT}"
        printf "%b    If there is an existing DigiByte Node installed on this system,\\n" "${INDENT}"
        printf "%b    it will not be monitored.\\n" "${INDENT}"
        printf "\\n"
        printf "%b 4. ${txtbld}EXIT${txtrst}\\n" "${INDENT}"
        printf "%b    Exit DigiNode Dashboard.\\n" "${INDENT}"
        printf "\\n"
        read -n 1 -r -s -p "                  Please choose option 1, 2, 3 or 4: "        
        printf "\\n" 

      if [[ $REPLY =~ ^[3]$ ]]; then
        printf "\\n" 
        printf "%b Skip locating DigiByte Core install folder...\\n" "${INFO}"
        echo ""
        is_dgb_installed="no"
        DGB_STATUS="not_detected"
        SKIP_DETECTING_DIGIBYTE="YES"
      elif [[ $REPLY =~ ^[2]$ ]]; then
        printf "\\n" 
        printf "%b Running DigiNode Setup...\\n" "${INFO}"
        echo ""
        if [ "$DGNT_RUN_LOCATION" = "remote" ]; then
            exec curl -sSL setup.diginode.tools | bash -s -- --fulldiginode
        elif [ "$DGNT_RUN_LOCATION" = "local" ]; then
            ~/diginode-tools/diginode-setup.sh --fulldiginode
        fi  
        exit
      elif [[ $REPLY =~ ^[1]$ ]]; then
        printf "\\n" 
        printf "%b Prompting for absoute path of digibyte core install folder...\\n" "${INFO}"

        DGB_CORE_PATH=$(whiptail --inputbox "Please enter the absolute path of your DigiByte Core install folder.\\n\\nExample: /usr/bin/digibyted" 10 78 --title "Enter the absolute path of your DigiByte Node." 3>&1 1>&2 2>&3)
                                                                            # A trick to swap stdout and stderr.
        # Again, you can pack this inside if, but it seems really long for some 80-col terminal users.
        exitstatus=$?
        if [ $exitstatus == 0 ]; then
            printf "%b You entered the following path: $DGB_CORE_PATH\\n" "${INFO}"

            # Delete old ~/digibyte symbolic link
            if [ -h "$USER_HOME/digibyte" ]; then
                str="Deleting old 'digibyte' symbolic link from home folder..."
                printf "%b %s" "${INFO}" "${str}"
                rm $USER_HOME/digibyte
                printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
            fi

            # Create new symbolic link
            str="Creating new ~/digibyte symbolic link pointing at $DGB_CORE_PATH ..."
            printf "%b %s" "${INFO}" "${str}"
            ln -s $DGB_CORE_PATH $USER_HOME/digibyte
            printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
            printf "\\n"
            printf "%b Run DigiNode again to check your new symbolic link...\\n" "${INFO}"
            printf "\\n"
            exit
        else
            printf "%b %bYou cancelled entering the path to your DigiByte Core install folder.%b\\n" "${INDENT}" "${COL_LIGHT_RED}" "${COL_NC}"
            printf "\\n"
            printf "%b Tip: If you already have an existing DigiByte Node installed on this system, and\\n" "${INFO}"
            printf "%b would rather locate it manually, you can create a 'digibyte' symbolic link in your\\n" "${INDENT}"
            printf "%b home folder that points to the location of your existing DigiByte install folder:\\n" "${INDENT}"
            printf "\\n"
            printf "%b For example: ${txtbld}ln -s /usr/bin/digibyted ~/digibyte${txtrst}\\n" "${INDENT}"
            printf "\\n"
            exit
        fi      

      else
        printf "\\n" 
        printf "%b Tip: If you already have an existing DigiByte Node installed on this system, and\\n" "${INFO}"
        printf "%b would rather locate it manually, you can create a 'digibyte' symbolic link in your\\n" "${INDENT}"
        printf "%b home folder that points to the location of your existing DigiByte install folder:\\n" "${INDENT}"
        printf "\\n"
        printf "%b For example: ${txtbld}ln -s /usr/bin/digibyted ~/digibyte${txtrst}\\n" "${INDENT}"
        printf "\\n"
        exit
      fi
      printf "\\n"
}

# Check if this DigiNode was setup using the official install script
# (Looks for a hidden file in the 'digibyte' install directory - .officialdiginode)
digibyte_check_official() {

    printf " =============== Checking: DigiByte Node ===============================\\n\\n"
    # ==============================================================================

    if [ -f "$DGB_INSTALL_LOCATION/.officialdiginode" ]; then
        printf "%b Checking for Official DigiNode Install of DigiByte Core: %bDETECTED%b\\n" "${TICK}" "${COL_LIGHT_GREEN}" "${COL_NC}"
        printf "\\n"
        is_dgb_installed="yes"
    else
        printf "%b Checking for Official DigiNode Install of DigiByte Core: %bNOT DETECTED%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
        printf "\\n"
        printf "%b This script will attempt to detect your setup but may require you to make\\n" "${INDENT}"
        printf "%b manual changes to make it work. It is possible things may break.\\n" "${INDENT}"
        printf "%b For best results use DigiNode Tools to setup your DigiNode.\\n" "${INDENT}"
        printf "\\n"
        is_dgb_installed="maybe"
    fi

}


# Run checks to be sure that digibyte node is installed and running
is_dgbnode_installed() {

    # Set local variables for DigiByte Core checks
    local find_dgb_folder
    local find_dgb_binaries
    local find_dgb_data_folder
    local find_dgb_conf_file
    local find_dgb_service

    # Begin check to see that DigiByte Core is installed
    printf "%b Looking for DigiByte Core...\\n" "${INFO}"
    printf "\\n"

    # Check for digibyte core install folder in home folder (either 'digibyte' folder itself, or a symbolic link pointing to it)
    if [ -h "$DGB_INSTALL_LOCATION" ]; then
      find_dgb_folder="yes"
      is_dgb_installed="maybe"
      if [ $VERBOSE_MODE = true ]; then
          printf "%b digibyte symbolic link found in home folder.\\n" "${TICK}"
      fi
    else
      if [ -e "$DGB_INSTALL_LOCATION" ]; then
      find_dgb_folder="yes"
      is_dgb_installed="maybe"
      if [ $VERBOSE_MODE = true ]; then
          printf "%b digibyte folder found in home folder.\\n" "${TICK}"
      fi
      else
        printf "\\n"
        printf "%b %bERROR: Unable to detect DigiByte Node install folder%b\\n" "${INFO}" "${COL_LIGHT_RED}" "${COL_NC}"
        printf "%b This script is unable to detect your DigiByte Core installation folder\\n" "${INDENT}"
        if [ "$LOCATE_DIGIBYTE" = true ]; then
            is_dgb_installed="no"
            locate_digibyte_node
        else
            printf "\\n"
            is_dgb_installed="no"
        fi
      fi
    fi

    # Check if digibyted is installed

    if [ -f "$DGB_DAEMON" -a -f "$DGB_CLI" ]; then
      find_dgb_binaries="yes"
      is_dgb_installed="yes"
      if [ $VERBOSE_MODE = true ]; then
          printf "%b Digibyte Core Binaries located: ${TICK} digibyted ${TICK} digibyte-cli\\n" "${TICK}"
      fi
    else
        printf "%b %bERROR: Unable to locate DigiByte Core binaries.%b\\n" "${INFO}" "${COL_LIGHT_RED}" "${COL_NC}"
        printf "%b This script is unable to find your DigiByte Core binaries - digibyte & digibye-cli.\\n" "${INDENT}"
        if [ "$LOCATE_DIGIBYTE" = true ] && [ "$SKIP_DETECTING_DIGIBYTE" != "YES" ]; then
            is_dgb_installed="no"
            locate_digibyte_node
        else
            printf "\\n"
            is_dgb_installed="no"
        fi
    fi

      # Is Dual Node detected?
      str="Is a DigiByte Dual Node detected?..."
      printf "%b %s" "${INFO}" "${str}"
      if [ -f "$DGB2_SYSTEMD_SERVICE_FILE" ] || [ -f "$DGB2_UPSTART_SERVICE_FILE" ]; then
          DGB2_STATUS="installed"
          printf "%b%b %s YES!\\n" "${OVER}" "${TICK}" "${str}"
          DGB_DUAL_NODE="YES"
          sed -i -e "/^DGB_DUAL_NODE=/s|.*|DGB_DUAL_NODE=\"YES\"|" $DGNT_SETTINGS_FILE
      else
          DGB2_STATUS="not_detected"
          printf "%b%b %s NO!\\n" "${OVER}" "${CROSS}" "${str}"
          DGB_DUAL_NODE="NO"
          sed -i -e "/^DGB_DUAL_NODE=/s|.*|DGB_DUAL_NODE=\"NO\"|" $DGNT_SETTINGS_FILE
      fi

    # Check if digibyte core is configured to run as a service

    if [ -f "$DGB_SYSTEMD_SERVICE_FILE" ] || [ -f "$DGB_UPSTART_SERVICE_FILE" ]; then
      find_dgb_service="yes"
      if [ $VERBOSE_MODE = true ]; then
          if [ "$DGB_DUAL_NODE" = "YES" ]; then
            printf "%b Primary DigiByte Node service file is installed\\n" "${TICK}"
          else
            printf "%b DigiByte Node service file is installed\\n" "${TICK}"
          fi
      fi
    else
        printf "%b %bWARNING: digibyted.service not found%b\\n" "${WARN}" "${COL_LIGHT_RED}" "${COL_NC}"
        printf "%b To ensure your DigiByte Node stays running 24/7, it is a good idea to setup\\n" "${INDENT}"
        printf "%b DigiByte daemon to run as a service. If you already have a systemd service file\\n" "${INDENT}"
        printf "%b to run 'digibyted', you can rename it to /etc/systemd/system/digibyted.service\\n" "${INDENT}"
        printf "%b so that this script can find it. If you wish to setup your DigiByte Node to run\\n" "${INDENT}"
        printf "%b as a service, you can use DigiNode Setup.\\n" "${INDENT}"
        printf "\\n"
        local dgb_service_warning="yes"
    fi

    # Check for .digibyte data directory

    if [ -d "$DGB_SETTINGS_LOCATION" ]; then
      find_dgb_settings_folder="yes"
      if [ $VERBOSE_MODE = true ]; then
          printf "%b ~/.digibyte settings folder located\\n" "${TICK}"
      fi
    else
        printf "%b %bERROR: ~/.digibyte settings folder not found.%b\\n" "${INFO}" "${COL_LIGHT_RED}" "${COL_NC}"
        printf "%b The DigiByte settings folder contains your wallet and digibyte.conf\\n" "${INDENT}"
        printf "%b in addition to the blockchain data itself. The folder was not found in\\n" "${INDENT}"
        printf "%b the expected location here: $DGB_DATA_LOCATION\\n" "${INDENT}"
        printf "\\n"
    fi

    # Check digibyte.conf file can be found

    if [ -f "$DGB_CONF_FILE" ]; then
        find_dgb_conf_file="yes"
        printf "%b digibyte.conf file located.\\n" "${TICK}"
        scrape_digibyte_conf
    else
        printf "%b %bERROR: digibyte.conf not found.%b\\n" "${INFO}" "${COL_LIGHT_RED}" "${COL_NC}"
        printf "%b The digibyte.conf contains important configuration settings for\\n" "${INDENT}"
        printf "%b your node. DigiNode Setup can help you create one.\\n" "${INDENT}"
        printf "%b The expected location is here: $DGB_CONF_FILE\\n" "${INDENT}"
        printf "\\n"
        if [ "$is_dgb_installed" = "yes" ]; then
            exit 1
        fi
    fi

    # If digibyed service is failing, then display the error
    if [ $(systemctl is-active digibyted) = 'failed' ] && [ "$is_dgb_installed" = "yes" ]; then

        local known_dgb_service_error
        known_dgb_service_error="no"

        IS_CHAIN_CONFIG_VALID=$(digibyted stop 2>&1 | grep -Eo "Invalid combination of -regtest, -signet, -testnet and -chain.")
        if [ "$IS_CHAIN_CONFIG_VALID" = "Invalid combination of -regtest, -signet, -testnet and -chain." ]; then
            known_dgb_service_error="yes"
            printf "\\n"
            printf "%b %bERROR: Invalid combination of -regtest, -signet, -testnet and -chain.%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
            printf "\\n"
            printf "%b Your digibyte.conf file contains an invalid combination -regtest, -signet,\\n" "${INDENT}"
            printf "%b -testnet and -chain. You can use at most one. For this reason, the DigiByte daemon.\\n" "${INDENT}"
            printf "%b is unable to start. Please edit your digibyte.conf to fix this:\\n" "${INDENT}"
            printf "\\n"
            printf "%b   %bdiginode --dgbconf%b\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "\\n"
            printf "%b Restart DigiByte daemon when done:\\n" "${INDENT}"
            printf "\\n"
            printf "%b   %bdiginode --dgbrestart%b\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "\\n"
            exit 1
        fi

        if [ $known_dgb_service_error = "no" ]; then
            printf "\\n"
            printf "%b %bERROR: digibyted service does not appear to be running.%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
            printf "\\n"
            DGB_STATUS="stopped"
        fi

        # Kill digibyted in case it started running by accident
 #       dgb_process_id=$(pgrep digibyted)
 #       if [ "$dgb_process_id" != "" ]; then
 #           kill -9 $dgb_process_id
 #       fi
 #       printf "\\n"
 #       exit 1

    fi

    # Find out which DGB network is running - main, test, regtest, signet
    if [ "$DGB_DUAL_NODE" = "YES" ]; then
        str="Checking primary DigiByte Node chain..."
    else
        str="Checking DigiByte Node chain..."
    fi
    printf "%b %s" "${INFO}" "${str}"

    # Query if DigiByte Core is running the mainn, test, regtest ro signet chain
    query_digibyte_chain

    if [ "$DGB_NETWORK_CURRENT" = "TESTNET" ] && [ "$DGB_NETWORK_CURRENT_LIVE" = "YES" ]; then 
        printf "%b%b %s %bTESTNET%b (live)\\n" "${OVER}" "${TICK}" "${str}" "${COL_LIGHT_YEL}" "${COL_NC}"
    elif [ "$DGB_NETWORK_CURRENT" = "REGTEST" ] && [ "$DGB_NETWORK_CURRENT_LIVE" = "YES" ]; then 
        printf "%b%b %s %bREGTEST%b (live)\\n" "${OVER}" "${TICK}" "${str}" "${COL_LIGHT_YEL}" "${COL_NC}"
    elif [ "$DGB_NETWORK_CURRENT" = "SIGNET" ] && [ "$DGB_NETWORK_CURRENT_LIVE" = "YES" ]; then 
        printf "%b%b %s %SIGNET%b (live)\\n" "${OVER}" "${TICK}" "${str}" "${COL_LIGHT_YEL}" "${COL_NC}"
    elif [ "$DGB_NETWORK_CURRENT" = "MAINNET" ] && [ "$DGB_NETWORK_CURRENT_LIVE" = "YES" ]; then 
        printf "%b%b %s MAINNET (live)\\n" "${OVER}" "${TICK}" "${str}"
    elif [ "$DGB_NETWORK_CURRENT" = "TESTNET" ] && [ "$DGB_NETWORK_CURRENT_LIVE" = "NO" ]; then 
        printf "%b%b %s %bTESTNET%b (from digibyte.conf)\\n" "${OVER}" "${TICK}" "${str}" "${COL_LIGHT_YEL}" "${COL_NC}"
    elif [ "$DGB_NETWORK_CURRENT" = "REGTEST" ] && [ "$DGB_NETWORK_CURRENT_LIVE" = "NO" ]; then 
        printf "%b%b %s %bREGTEST%b (from digibyte.conf)\\n" "${OVER}" "${TICK}" "${str}" "${COL_LIGHT_YEL}" "${COL_NC}"
    elif [ "$DGB_NETWORK_CURRENT" = "SIGNET" ] && [ "$DGB_NETWORK_CURRENT_LIVE" = "NO" ]; then 
        printf "%b%b %s %SIGNET%b (from digibyte.conf)\\n" "${OVER}" "${TICK}" "${str}" "${COL_LIGHT_YEL}" "${COL_NC}"
    elif [ "$DGB_NETWORK_CURRENT" = "MAINNET" ] && [ "$DGB_NETWORK_CURRENT_LIVE" = "NO" ]; then 
        printf "%b%b %s MAINNET (from digibyte.conf)\\n" "${OVER}" "${TICK}" "${str}"
    fi



    # Get current listening port
    query_digibyte_port

    # Show current listening port of primary DigiByte Node
    if [ "$DGB_LISTEN_PORT" != "" ] && [ "$DGB_LISTEN_PORT_LIVE" = "YES" ]; then
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
            printf "%b Primary DigiByte Node listening port: $DGB_LISTEN_PORT (live)\\n" "${INFO}"
        else
            printf "%b DigiByte Node listening port: $DGB_LISTEN_PORT (live)\\n" "${INFO}"
        fi
    elif [ "$DGB_LISTEN_PORT" != "" ] && [ "$DGB_LISTEN_PORT_LIVE" = "NO" ]; then
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
            printf "%b Primary DigiByte Node listening port: $DGB_LISTEN_PORT (from digibyte.conf)\\n" "${INFO}"
        else
            printf "%b DigiByte Node listening port: $DGB_LISTEN_PORT (from digibyte.conf)\\n" "${INFO}"
        fi
    fi

    # Show current listening port of secondary DigiByte Node
    if [ "$DGB_DUAL_NODE" = "YES" ]; then
        if [ "$DGB2_LISTEN_PORT" != "" ] && [ "$DGB2_LISTEN_PORT_LIVE" = "YES" ]; then
            printf "%b Secondary DigiByte Node listening port: $DGB2_LISTEN_PORT (live)\\n" "${INFO}"
        elif [ "$DGB2_LISTEN_PORT" != "" ] && [ "$DGB2_LISTEN_PORT_LIVE" = "NO" ]; then
            printf "%b Secondary DigiByte Node listening port: $DGB2_LISTEN_PORT (from digibyte.conf)\\n" "${INFO}"
        fi
    fi


    # Get maxconnections from digibyte.conf
    query_digibyte_maxconnections
    if [ "$DGB_MAXCONNECTIONS" != "" ]; then
      printf "%b DigiByte Core max connections: $DGB_MAXCONNECTIONS\\n" "${INFO}"
    fi

    printf "\\n"

    # Run checks to see DigiByte Core is running

    # Check if digibyte daemon is running as a service.
    if [ $(systemctl is-active digibyted) = 'active' ]; then
       if [ $VERBOSE_MODE = true ]; then
          if [ "$DGB_DUAL_NODE" = "YES" ]; then
                printf "  %b Primary DigiByte Node is running as a service\\n" "${TICK}"
            else
                printf "  %b DigiByte Node is running as a service\\n" "${TICK}"
            fi
       fi
       DGB_STATUS="running"
    else
      # Check if digibyted is running (but not as a service).
      if [ "" != "$(pgrep digibyted)" ] && [ "$DGB_DUAL_NODE" = "NO" ]; then
          if [ $VERBOSE_MODE = true ]; then
            printf "  %b DigiByte daemon is running\\n" "${TICK}"
            # Don't display service warning mesage if it has already been shown above
            if [ "$dgb_service_warning" = "yes" ]; then
              printf "\\n"
              printf "%b %bWARNING: digibyted is not currently running as a service%b\\n" "${WARN}" "${COL_LIGHT_RED}" "${COL_NC}"
              printf "%b DigiNode Setup can help you to setup digibyted to run as a service.\\n" "${INDENT}"
              printf "%b This ensures that your DigiByte Node starts automatically at boot and\\n" "${INDENT}"
              printf "%b will restart automatically if it crashes for some reason. This is the preferred\\n" "${INDENT}"
              printf "%b way to run a DigiByte Node and helps to ensure it is kept running 24/7.\\n" "${INDENT}"
              printf "\\n"
            fi
          fi
          DGB_STATUS="running"
      else
        # Finally, check if digibyte-qt
        if [ "" != "$(pgrep digibyte-qt)" ]; then
            if [ $VERBOSE_MODE = true ]; then
              printf "%b digibyte-qt is running\\n" "${TICK}"
            fi
            DGB_STATUS="running"
        # Exit if digibyted is not running
        else
#          printf "\\n"
#          printf "%b %bERROR: DigiByte daemon is not running.%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
#          printf "%b DigiNode Dashboard cannot start as your DigiByte Node is not currently running.\\n" "${INDENT}"
#          printf "%b Please start digibyted and then relaunch the Dashboard.\\n" "${INDENT}"
#          printf "%b DigiNode Setup can help you to setup DigiByte daemon to run as a service\\n" "${INDENT}"
#          printf "%b so that it launches automatically at boot.\\n" "${INDENT}"
#          printf "\\n"
          DGB_STATUS="stopped"
        fi
      fi
    fi

    # Tell user to reboot if the RPC username or password in digibyte.conf have recently been changed
    if [ "$DGB_STATUS" = "running" ]; then
        IS_RPC_CREDENTIALS_CHANGED=$(sudo -u $USER_ACCOUNT dgb_cli getblockcount 2>&1 | grep -Eo "Incorrect rpcuser or rpcpassword")
        if [ "$IS_RPC_CREDENTIALS_CHANGED" = "Incorrect rpcuser or rpcpassword" ]; then
            printf "\\n"
            printf "%b %bERROR: Incorrect rpcuser or rpcpassword.%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
            printf "\\n"
            printf "%b The RPC credentials have been changed. You need to run DigiNode Setup\\n" "${INDENT}"
            printf "%b and choose 'Update' from the menu to update your settings.\\n" "${INDENT}"
            printf "%b To do this now enter:\\n" "${INDENT}"
            printf "\\n"
            printf "%b   %bdiginode-setup%b\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "\\n"
            exit
        fi
        IS_RPC_PORT_CHANGED=$(sudo -u $USER_ACCOUNT dgb_cli getblockcount 2>&1 | grep -Eo "Could not connect to the server")
        if [ "$IS_RPC_PORT_CHANGED" = "Could not connect to the server" ]; then
            printf "\\n"
            printf "%b %bERROR: Could not connect to the digibyed server.%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
            printf "\\n"
            printf "%b The RPC credentials have been changed. Try restarting the DigiByte daemon:\\n" "${INDENT}"
            printf "\\n"
            printf "%b   %bdiginode --dgbrestart%b\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "\\n"
            printf "%b If that fails, you need to run DigiNode Setup and choose 'Update' from\\n" "${INDENT}"
            printf "%b the menu to update your settings. To do this now enter:\\n" "${INDENT}"
            printf "\\n"
            printf "%b   %bdiginode-setup%b\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "\\n"
            exit
        fi
    fi

    # Display message if the DigiByte Node is running okay

    if [ "$find_dgb_folder" = "yes" ] && [ "$find_dgb_binaries" = "yes" ] && [ "$find_dgb_settings_folder" = "yes" ] && [ "$find_dgb_conf_file" = "yes" ] && [ "$DGB_STATUS" = "running" ]; then
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
            printf "%b %bPrimary DigiByte Node Status: RUNNING%b\\n" "${TICK}" "${COL_LIGHT_GREEN}" "${COL_NC}"
        else
            printf "%b %bDigiByte Node Status: RUNNING%b\\n" "${TICK}" "${COL_LIGHT_GREEN}" "${COL_NC}"
        fi
    elif [ "$find_dgb_folder" = "yes" ] && [ "$find_dgb_binaries" = "yes" ] && [ "$find_dgb_settings_folder" = "yes" ] && [ "$find_dgb_conf_file" = "yes" ]; then
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
            printf "%b %bPrimary DigiByte Node Status: STOPPED%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
            DGB_STATUS="stopped"
        else
            printf "%b %bDigiByte Node Status: STOPPED%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
            DGB_STATUS="stopped"
        fi
    fi

    # If available, is the secondary DigiByte Node running?
    if [ "$find_dgb_folder" = "yes" ] && [ "$find_dgb_binaries" = "yes" ] && [ "$find_dgb_settings_folder" = "yes" ] && [ "$find_dgb_conf_file" = "yes" ]; then
        if [ "$DGB_DUAL_NODE" = "YES" ]; then
          if check_service_active "digibyted-testnet"; then
              DGB2_STATUS="running"
              printf "\\n"
              printf "%b %bSecondary DigiByte Node Status: RUNNING%b\\n" "${TICK}" "${COL_LIGHT_GREEN}" "${COL_NC}"
          else
              DGB2_STATUS="notrunning"
              printf "\\n"
              printf "%b %bSecondary DigiByte Node Status: STOPPED%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
          fi
        fi
    fi

    if [ "$is_dgb_installed" = "no" ]; then
        printf "%b %bDigiByte Node Status: NOT DETECTED%b\\n" "${INFO}" "${COL_LIGHT_RED}" "${COL_NC}"
        DGB_STATUS="not_detected"
    fi

    printf "\\n"

}


# Check if this DigiNode was setup using the official install script
# (Looks for a hidden file in the 'digibyte' install directory - .officialdiginode)
digiasset_check_official() {

    printf " =============== Checking: DigiAsset Node ===============================\\n\\n"
    # ===============================================================================

    if [ -f "$DGA_INSTALL_LOCATION/.officialdiginode" ]; then
        printf "%b Checking for Official DigiNode Install of DigiAsset Node: %bDETECTED%b\\n" "${TICK}" "${COL_LIGHT_GREEN}" "${COL_NC}"
        printf "\\n"
        is_dga_installed="yes"
    elif [ -d "$DGA_INSTALL_LOCATION" ]; then
        printf "%b Checking for Official DigiNode Install of DigiAsset Node: %bNOT DETECTED%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
        printf "\\n"
        printf "%b DigiNode Setup was not used to install this DigiAsset Node.\\n" "${INFO}"
        printf "%b This script will attempt to detect your setup but may require you to make\\n" "${INDENT}"
        printf "%b manual changes to make it work. It is possible things may break.\\n" "${INDENT}"
        printf "%b For best results use DigiNode Setup.\\n" "${INDENT}"
        printf "\\n"
        is_dga_installed="maybe"
    else
        printf "%b Checking for DigiAsset Node: %bNOT INSTALLED%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
        printf "\\n"
        printf "%b A DigiAsset Node does not appear to be installed.\\n" "${INFO}"
        printf "%b You can install it using DigiNode Setup.\\n" "${INDENT}"
        printf "\\n"
        is_dga_installed="no"
    fi
}



# Check if the DigAssets Node is installed and running
is_dganode_installed() {

    # Begin check to see that DigiAsset Node is installed
    printf "%b Looking for DigiAsset Node...\\n" "${INFO}"
    printf "\\n"

    ###############################################################
    # Perform initial checks for required DigiAsset Node packages #
    ###############################################################


    # Get the local version number of Node.js (this will also tell us if it is installed)
    NODEJS_VER_LOCAL=$(nodejs --version 2>/dev/null | sed 's/v//g')

    # Later versions use purely the 'node --version' command, (rather than Node.js)
    if [ "$NODEJS_VER_LOCAL" = "" ]; then
        NODEJS_VER_LOCAL=$(node -v 2>/dev/null | sed 's/v//g')
    fi

    # Let's check if Node.js is already installed
    str="Is Node.js already installed?..."
    printf "%b %s" "${INFO}" "${str}"
    if [ "$NODEJS_VER_LOCAL" = "" ]; then
        NODEJS_STATUS="not_detected"
        printf "%b%b %s NO!\\n" "${OVER}" "${CROSS}" "${str}"
        sed -i -e "/^NODEJS_VER_LOCAL=/s|.*|NODEJS_VER_LOCAL=|" $DGNT_SETTINGS_FILE
    else
        NODEJS_STATUS="installed"
        sed -i -e "/^NODEJS_VER_LOCAL=/s|.*|NODEJS_VER_LOCAL=\"$NODEJS_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s YES!   Found: Node.js v${NODEJS_VER_LOCAL}\\n" "${OVER}" "${TICK}" "${str}"
    fi

    # Get current Node.js major version
    if [ "$NODEJS_STATUS" = "installed" ]; then
        str="Is Node.js at least version 16?..."
        NODEJS_VER_LOCAL_MAJOR=$(echo $NODEJS_VER_LOCAL | cut -d'.' -f 1)
        if [ "$NODEJS_VER_LOCAL_MAJOR" != "" ]; then
            printf "%b %s" "${INFO}" "${str}"
            if [ "$NODEJS_VER_LOCAL_MAJOR" -lt "16" ]; then
                printf "%b%b %s NO!\\n" "${OVER}" "${CROSS}" "${str}"
                nodejs_installed="no"
                STARTWAIT="yes"
            else
                printf "%b%b %s YES!\\n" "${OVER}" "${TICK}" "${str}"
                DGA_STATUS="nodejsinstalled"
                nodejs_installed="yes"
            fi
        fi
    else
        nodejs_installed="no"
        STARTWAIT="yes"
    fi

    # Let's check if Kubo is already installed
    IPFS_VER_LOCAL=$(ipfs --version 2>/dev/null | cut -d' ' -f3)
    if [ "$IPFS_VER_LOCAL" = "" ]; then
        ipfs_installed="no"
        STARTWAIT="yes"
    else
        if [ "$DGA_STATUS" = "nodejsinstalled" ]; then
            DGA_STATUS="ipfsinstalled"
        fi
        ipfs_installed="yes"
      fi

      # Display if DigiAsset Node packages are installed

      if [ "$nodejs_installed" = "yes" ] && [ "$ipfs_installed" = "yes" ]; then 
        printf "%b DigiAsset Node packages are installed: ${TICK} Kubo ${TICK} NodeJS\\n" "${TICK}"
      else
        printf "%b DigiAsset Node packages are NOT installed:" "${CROSS}"
        if [ $ipfs_installed = "yes" ]; then
          printf "${TICK} Kubo"
        else
          printf "${CROSS} Kubo"
        fi
        if [ $nodejs_installed = "yes" ]; then
          printf "${TICK} NodeJS"
        else
          printf "${CROSS} NodeJS"
        fi
          printf "\\n"
          if [ "$nodejs_installed" = "no" ]; then
              printf "%b NodeJS is required to run a DigiAsset Node and is not currently installed.\\n" "${INFO}"
          fi
          if [ "$ipfs_installed" = "no" ]; then
              printf "%b Kubo is not installed. JS-IPFS will be used.\\n" "${INFO}"
          fi

          STARTWAIT="yes"
        fi

      # Check if ipfs service is running. Required for DigiAssets server.

      # ps aux | grep ipfs

      # If Kubo is installed, check if the daemon is running
      if [ "$ipfs_installed" = "yes" ]; then

          if [ "" = "$(pgrep ipfs)" ]; then
              printf "%b IPFS Kubo daemon is NOT running\\n" "${CROSS}"
              ipfs_running="no"
              DGA_STATUS="not_detected"
          else
              printf "%b IPFS Kubo daemon is running\\n" "${TICK}"
              if [ "$DGA_STATUS" = "ipfsinstalled" ]; then
                DGA_STATUS="ipfsrunning"
              fi
              ipfs_running="yes"
          fi

      fi

        # Check to see if the DigiAsset Node is running, even if IPFS isn't running or installed (this means it is likely using js-IPFS)
        if [ "$ipfs_running" = "no" ] || [ "$DGA_STATUS" = "not_detected" ]; then

            DGA_CONSOLE_QUERY=$(curl --max-time 4 localhost:8090/api/status/console.json 2>/dev/null)
            if [ "$DGA_CONSOLE_QUERY" != "" ]; then
                ipfs_running="yes"
                DGA_STATUS="ipfsrunning"
                printf "%b js-IPFS is likely being used\\n" "${TICK}"
            fi
        fi


      # Check for 'digiasset_node' index.js file

      if [ -f "$DGA_INSTALL_LOCATION/index.js" ]; then
        DGA_STATUS="installed" 
        printf "%b DigiAsset Node software is installed.\\n" "${TICK}"
      else
          printf "%b DigiAsset Node software cannot be found.\\n" "${CROSS}"
          printf "\\n"
          DGA_STATUS="not_detected"
          STARTWAIT="yes"
      fi


    # If we know DigiAsset Node is installed, let's check if it is actually running
    # First we'll see if it is running using the command: node index.js

    if [ "$DGA_STATUS" = "installed" ]; then
        IS_DGANODE_RUNNING=$(pgrep -f "node index.js")
        if [ "$IS_DGANODE_RUNNING" != "" ]; then
            DGA_STATUS="running"
            IS_DGANODE_RUNNING="yes"
            do_pm2_check=false
            printf "%b DigiAsset Node is running with 'node index.js'\\n\\n" "${INFO}"
            printf "%b %bDigiAsset Node Status: RUNNING%b\\n" "${INFO}" "${COL_LIGHT_GREEN}" "${COL_NC}"
        else
            printf "%b DigiAsset Node is not running with 'node index.js'\\n" "${INFO}"
            do_pm2_check=true
        fi

         # If that didn't work, check if it is running using PM2

        if [ "$do_pm2_check" = true ]; then
           
            IS_PM2_RUNNING=$(pm2 pid digiasset 2>/dev/null)

            # In case it has not been named, double check
            if [ "$IS_PM2_RUNNING" = "" ]; then
                IS_PM2_RUNNING=$(pm2 pid index 2>/dev/null)
            fi

            if [ "$IS_PM2_RUNNING" = "" ]; then
                DGA_STATUS="stopped"
                STARTWAIT="yes"
                printf "%b DigiAsset Node PM2 Service does not exist.\\n\\n" "${INFO}"
                printf "%b %bDigiAsset Node Status: NOT RUNNING%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
            elif [ "$IS_PM2_RUNNING" = "0" ]; then
                DGA_STATUS="stopped"
                STARTWAIT="yes"
                printf "%b DigiAsset Node PM2 Service is stopped.\\n\\n" "${INFO}"
                printf "%b %bDigiAsset Node Status: NOT RUNNING%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
            else
                DGA_STATUS="running"
                printf "%b DigiAsset Node PM2 Service is running.\\n\\n" "${INFO}"
                printf "%b %bDigiAsset Node Status: RUNNING%b\\n" "${TICK}" "${COL_LIGHT_GREEN}" "${COL_NC}"
            fi    
        fi
    elif [ "$DGA_STATUS" = "not_detected" ]; then
        printf "%b %bDigiAsset Node Status: NOT DETECTED%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
        STARTWAIT="yes"
    elif [ "$DGA_STATUS" != "" ]; then
        printf "%b %bDigiAsset Node Status: NOT RUNNING%b\\n" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
        STARTWAIT="yes"
    fi

    printf "\\n"

}

# Get RPC CREDENTIALS from digibyte.conf
check_dgb_rpc_credentials() {

    if [ -f "$DGB_CONF_FILE" ]; then

        # Store the DigiByte Core verion as a single digit
        DGB_LOCAL_VER_DIGIT_QUERY="${DGB_LOCAL_VER:0:1}"
        if [ "$DGB_LOCAL_VER_DIGIT_QUERY" != "" ]; then
            DGB_LOCAL_VER_DIGIT=$DGB_LOCAL_VER_DIGIT_QUERY
        fi

        # Get RPC credentials
        query_digibyte_rpc

      if [ "$RPC_USER" != "" ] && [ "$RPC_PASSWORD" != "" ] && [ "$RPC_PORT" != "" ] && [ "$RPC_BIND" != "error" ]; then
        RPC_CREDENTIALS_OK="yes"
        printf "%b DigiByte RPC credentials found: ${TICK} Username     ${TICK} Password\\n" "${TICK}"
        printf "                                      ${TICK} RPC Port     ${TICK} Bind\\n\\n" "${TICK}"
      else
        RPC_CREDENTIALS_OK="NO"
        printf "%b %bERROR: DigiByte RPC credentials are missing:%b" "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
        if [ "$RPC_USER" != "" ]; then
          printf "${TICK}"
        else
          printf "${CROSS}"
        fi
        printf " Username     "
        if [ "$RPC_PASSWORD" != "" ]; then
          printf "${TICK}"
        else
          printf "${CROSS}"
        fi
        printf " Password\\n"
        printf "                                                  "
        if [ "$RPC_PORT" != "" ]; then
          printf "${TICK}"
        else
          printf "${CROSS}"
        fi
        printf " RPC Port     "
        if [ "$RPC_BIND" = "error" ]; then
          printf "${CROSS}"
        else
          printf "${TICK}"
        fi
        printf " Bind\n"
        printf "\\n"

        # Exit if there a missing RPC credentials and the DigiAsset Node is running
        if [ "$DGA_STATUS" = "running" ]; then
            printf "%b You need to add the missing DigiByte Core RPC credentials to your digibyte.conf file.\\n" "${INFO}"
            printf "%b Without them your DigiAsset Node is unable to communicate with your DigiByte Node.\\n" "${INDENT}"
            printf "\\n"
            printf "%b Edit the digibyte.conf file:\\n" "${INDENT}"
            printf "\\n"
            printf "%b   %bdiginode --dgbconf%b\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "\\n"
            printf "%b Check that the following is included in the [${DGB_NETWORK_CHAIN}] section:\\n" "${INDENT}"
            printf "\\n"
            if [ "$RPC_USER" = "" ]; then
                printf "%b   rpcuser=desiredusername      # change 'desiredusername' to something else\\n" "${INDENT}"
            fi
            if [ "$RPC_PASSWORD" = "" ]; then
                printf "%b   rpcpassword=desiredpassword  # change 'desiredpassword' to something else\\n" "${INDENT}"
            fi
            if [ "$RPC_PORT" = "" ] && [ "$DGB_NETWORK_CHAIN" = "main" ]; then
                printf "%b   rpcport=14022# best to leave this as is\\n" "${INDENT}"
            fi
            if [ "$RPC_PORT" = "" ] && [ "$DGB_NETWORK_CHAIN" = "test" ]; then
                printf "%b   rpcport=$DGB_TESTNET_RPCPORT\\n" "${INDENT}"
            fi
            if [ "$RPC_PORT" = "" ] && [ "$DGB_NETWORK_CHAIN" = "regtest" ]; then
                printf "%b   rpcport=18443\\n" "${INDENT}"
            fi
            if [ "$RPC_BIND" = "error" ]; then
                printf "%b   rpcbind=127.0.0.1            \\n" "${INDENT}"
            fi
            printf "\\n"
            printf "%b Restart DigiByte Core when you are done: \\n" "${INDENT}"
            printf "\\n"
            printf "%b   %bdiginode --dgbrestart%b\\n" "${INDENT}" "${COL_BOLD_WHITE}" "${COL_NC}"
            printf "\\n"
            exit 1
        fi
      fi
    fi
}

# Query the DigiAsset Node console for the current status
update_dga_console() {

if [ "$DGA_STATUS" = "running" ] || [ "$DGA_STATUS" = "stopped" ]; then

    DGA_CONSOLE_QUERY=$(curl --max-time 4 localhost:8090/api/status/console.json 2>/dev/null)

    if [ "$DGA_CONSOLE_QUERY" != "" ]; then

        DGA_STATUS="running"

        DGA_PORT_QUERY=$(curl --max-time 0.01 localhost:8090/api/status/port.json 2>/dev/null)
        DGA_PAYOUT_ADDRESS=$(cat $DGA_SETTINGS_FILE | jq .optIn.payout | sed 's/"//g')

        DGA_CONSOLE_WALLET=$(echo "$DGA_CONSOLE_QUERY" | jq | grep Wallet: | cut -d'm' -f 2 | cut -d'\' -f 1)
        DGA_CONSOLE_STREAM=$(echo "$DGA_CONSOLE_QUERY" | jq | grep Stream: | cut -d'm' -f 3 | cut -d'\' -f 1)
        DGA_CONSOLE_SECURITY=$(echo "$DGA_CONSOLE_QUERY" | jq | grep Security: | cut -d'm' -f 2 | cut -d'\' -f 1)
        DGA_CONSOLE_IPFS=$(echo "$DGA_CONSOLE_QUERY" | jq | grep IPFS: | cut -d'm' -f 2- | cut -d'\' -f 1)
        DGA_CONSOLE_BLOCK_HEIGHT=$(echo "$DGA_CONSOLE_QUERY" | jq | grep "Block Height:" | cut -d'm' -f 2- | cut -d'\' -f 1)

        IPFS_PORT_NUMBER=$(echo $DGA_CONSOLE_IPFS | sed 's/[^0-9]//g')

        # If the console didn't provide a port number, get it direct from the port query
        if [ "$IPFS_PORT_NUMBER" = "" ] && [ "$DGA_PORT_QUERY" != "" ]; then
            IPFS_PORT_NUMBER=$DGA_PORT_QUERY
        fi

        is_blocked=$(echo "$DGA_CONSOLE_IPFS" | grep -Eo Blocked)
        is_running=$(echo "$DGA_CONSOLE_IPFS" | grep -Eo Running)
        is_sync_system_failed=$(echo "$DGA_CONSOLE_BLOCK_HEIGHT" | grep -Eo "Sync System Failed")

        # If DGA_CONSOLE_BLOCK_HEIGHT is an iteger (i.e. it is displaying the block height), format it with commas to make it easily readable
        if [[ $DGA_CONSOLE_BLOCK_HEIGHT =~ ^-?[0-9]+$ ]]; then
            DGA_CONSOLE_BLOCK_HEIGHT=$(printf "%'d" $DGA_CONSOLE_BLOCK_HEIGHT)
        fi


        # Is the IPFS port blocked
        if [ "$is_blocked" = "Blocked" ]; then
            IPFS_PORT_STATUS_CONSOLE="BLOCKED"
            IPFS_PORT_STATUS_COLOR=""
        elif [ "$is_running" = "Running" ]; then
            IPFS_PORT_STATUS_CONSOLE="OPEN"
            IPFS_PORT_STATUS_COLOR=""
        else
            IPFS_PORT_STATUS_CONSOLE="OPEN"
            IPFS_PORT_STATUS_COLOR="YELLOW"
        fi

        # Is the sync system failed
        if [ "$is_sync_system_failed" = "Sync System Failed" ]; then
            DGA_BLOCK_HEIGHT_COLOR="RED"
        elif [ "$DGA_CONSOLE_BLOCK_HEIGHT" = "Initializing" ]; then
            DGA_CONSOLE_BLOCK_HEIGHT="Initializing..."
            DGA_BLOCK_HEIGHT_COLOR="YELLOW"
        else
            DGA_BLOCK_HEIGHT_COLOR=""
        fi

    else
        DGA_STATUS="stopped"
    fi

fi  

}

# Format the DigiAsset Node console data
format_dga_console() {

# Format Stream
if [ "$DGA_CONSOLE_STREAM" = "Connected" ]; then
    DGA_CONSOLE_STREAM="[✓]"
else
    DGA_CONSOLE_STREAM="[✗]"
fi

# Format Security (PAssword)
if [ "$DGA_CONSOLE_SECURITY" = "Connected" ]; then
    DGA_CONSOLE_SECURITY="[✓]"
else
    DGA_CONSOLE_SECURITY="[✗]"
fi

# Format Wallet
if [ "$DGA_CONSOLE_WALLET" = "Connected" ]; then
    DGA_CONSOLE_WALLET="[✓]"
else
    DGA_CONSOLE_WALLET="[✗]"
fi

if [ "$DGA_PAYOUT_ADDRESS" = "null" ] || [ "$DGA_PAYOUT_ADDRESS" = "" ]; then
    DGA_PAYOUT_ADDRESS_STATUS="[✗]"
else
    DGA_PAYOUT_ADDRESS_STATUS="[✓]"
fi

#IPFS_PORT_STATUS_CONSOLE="BLOCKED"
#IPFS_PORT_STATUS_COLOR="YELLOW"
#DGA_BLOCK_HEIGHT_COLOR="YELLOW"

# Display IPFS Status in red if the port is blocked
if [ "$IPFS_PORT_STATUS_CONSOLE" = "BLOCKED" ]; then
    printf " ║ DIGIASSET NODE ║    IPFS STATUS ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "${txtbred}$DGA_CONSOLE_IPFS${txtrst}" " ║ "
elif [ "$IPFS_PORT_STATUS_COLOR" = "YELLOW" ]; then
    printf " ║ DIGIASSET NODE ║    IPFS STATUS ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "${txtbylw}$DGA_CONSOLE_IPFS${txtrst}" " ║ "
else
    printf " ║ DIGIASSET NODE ║    IPFS STATUS ║  " && printf "%-${col_width_dgb_uptime}s %-3s\n" "$DGA_CONSOLE_IPFS" " ║ "
fi

echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
if [ $term_width -gt 124 ]; then 
    printf " ║                ║    NODE STATUS ║  " && printf "%-${col_width_dga_status}s %-3s\n" "$DGA_CONSOLE_WALLET DigiByte Wallet Connection   $DGA_CONSOLE_STREAM Stream   $DGA_CONSOLE_SECURITY Password   $DGA_PAYOUT_ADDRESS_STATUS DGB Payout Address" " ║ "
elif [ $term_width -gt 111 ]; then 
    printf " ║                ║    NODE STATUS ║  " && printf "%-${col_width_dga_status}s %-3s\n" "$DGA_CONSOLE_WALLET Wallet Connection   $DGA_CONSOLE_STREAM Stream   $DGA_CONSOLE_SECURITY Password   $DGA_PAYOUT_ADDRESS_STATUS Payout Address" " ║ "
else
    printf " ║                ║    NODE STATUS ║  " && printf "%-${col_width_dga_status}s %-3s\n" "$DGA_CONSOLE_WALLET Wallet   $DGA_CONSOLE_STREAM Stream   $DGA_CONSOLE_SECURITY Password   $DGA_PAYOUT_ADDRESS_STATUS Payout" " ║ "
fi

echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
if [ "$DGA_BLOCK_HEIGHT_COLOR" = "RED" ]; then
    printf " ║                ║   BLOCK HEIGHT ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "ERROR: ${txtbred}$DGA_CONSOLE_BLOCK_HEIGHT${txtrst}" " ║ "
elif [ "$DGA_BLOCK_HEIGHT_COLOR" = "YELLOW" ]; then
    printf " ║                ║   BLOCK HEIGHT ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "${txtbylw}$DGA_CONSOLE_BLOCK_HEIGHT${txtrst}" " ║ "
else
    printf " ║                ║   BLOCK HEIGHT ║  " && printf "%-${col_width_dgb_uptime}s %-3s\n" "$DGA_CONSOLE_BLOCK_HEIGHT Blocks" " ║ "
fi

echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
if [ "$IS_AVAHI_INSTALLED" = "yes" ]; then

    # Setup IP6 display array
    webui_leftcol=" ║                ║         WEB UI ║  "
    webui_leftcol2=" ║                ║                ║  "
    webui_bothurl="http://$HOSTNAME.local:8090   http://$IP4_INTERNAL:8090"
    webui_bothurl_width=${#webui_bothurl}
    webui_bothurl1="http://$HOSTNAME.local:8090"
    webui_bothurl2="http://$IP4_INTERNAL:8090"

    # Display web UI urls
    if [ $term_width -gt $(( webui_bothurl_width + 41 )) ]; then
        db_content_c1_c2_c3f "$webui_leftcol" "$webui_bothurl"
    else
        db_content_c1_c2_c3f "$webui_leftcol" "$webui_bothurl1"
        db_content_c1_c2_c3f "$webui_leftcol2" "$webui_bothurl2"
    fi

else
    printf " ║                ║         WEB UI ║  " && printf "%-${col_width_dgb_uptime}s %-3s\n" "http://$IP4_INTERNAL:8090" " ║ "
fi

}

# Load the diginode.settings file if it exists. Create it if it doesn't. 
load_diginode_settings() {
    # Get saved variables from diginode.settings. Create settings file if it does not exist.
    if test -f $DGNT_SETTINGS_FILE; then
      # import saved variables from settings file
      printf "%b Importing diginode.settings file\\n" "${INFO}"
      source $DGNT_SETTINGS_FILE
    else
      # create diginode.settings file
      diginode_tools_create_settings
    fi
}

## Check if avahi-daemon is installed
is_avahi_installed() {

    printf " =============== Checking: Dependencies =================================\\n\\n"
    # ===============================================================================

    # Begin check to see that DigiByte Core is installed
    printf "%b Checking for missing packages...\\n" "${INFO}"

    REQUIRED_PKG="avahi-daemon"
    PKG_OK=$(dpkg-query -W --showformat='${Status}\n' $REQUIRED_PKG 2>/dev/null|grep "install ok installed")
    if [ "" = "$PKG_OK" ]; then
      printf "%b %bavahi-daemon is not currently installed.%b\\n"  "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
      printf "\\n"
      printf "%b Installing avahi-daemon is recommended if you are using a dedicated\\n" "${INFO}"
      printf "%b device to run your DigiNode such as a Raspberry Pi. It means\\n" "${INDENT}"
      printf "%b you can you can access it at the address ${HOSTNAME}.local\\n" "${INDENT}"
      printf "%b instead of having to remember the IP address. DigiNode Setup\\n" "${INDENT}"
      printf "%b can set this up for for you.\\n" "${INDENT}"
      printf "\\n"
    else
      printf "%b avahi-daemon is installed. URL: http://${HOSTNAME}.local:8090\\n"  "${TICK}"
      IS_AVAHI_INSTALLED="yes"
    fi
}

##  Check if jq package is installed
is_jq_installed() {
    REQUIRED_PKG="jq"
    PKG_OK=$(dpkg-query -W --showformat='${Status}\n' $REQUIRED_PKG|grep "install ok installed")
    if [ "" = "$PKG_OK" ]; then
      printf "%b jq is NOT installed.\\n"  "${CROSS}"
      printf "\\n"
      printf "%b jq is a required package and will be installed. It is required for\\n"  "${INFO}"
      printf "%b manipulating JSON files.\\n"  "${INDENT}"
      install_jq="yes"
      printf "\\n"
    else
      printf "%b jq is installed.\\n"  "${TICK}"
    fi
    printf "\\n"
}

##  Check if jq package is installed
is_sysstat_installed() {
    REQUIRED_PKG="sysstat"
    PKG_OK=$(dpkg-query -W --showformat='${Status}\n' $REQUIRED_PKG|grep "install ok installed")
    if [ "" = "$PKG_OK" ]; then
      printf "%b sysstat is NOT installed.\\n"  "${CROSS}"
      printf "\\n"
      printf "%b sysstat is a required package and will be installed. It contains\\n"  "${INFO}"
      printf "%b mpstat that is used for monitoring CPU usage.\\n"  "${INDENT}"
      install_sysstat="yes"
      printf "\\n"
    else
      printf "%b sysstat is installed.\\n"  "${TICK}"
    fi
    printf "\\n"
}


# Check if digibyte core wallet is enabled
is_wallet_enabled() {

if [ "$DGB_STATUS" = "running" ]; then

    printf " =============== Checking: DigiByte Wallet ==============================\\n\\n"
    # ===============================================================================

    if [ -f "$DGB_CONF_FILE" ]; then
      DGB_WALLET_STATUS=$(cat $DGB_CONF_FILE | grep disablewallet | cut -d'=' -f 2)
      if [ "$DGB_WALLET_STATUS" = "1" ]; then
        DGB_WALLET_STATUS="disabled"
        printf "%b %bDigiByte Wallet Status: DISABLED%b\\n"  "${CROSS}" "${COL_LIGHT_RED}" "${COL_NC}"
        if [ "$DGA_STATUS" = "running" ]; then
            printf "\\n"
            printf "%b The DigiByte Core wallet is required if you want to create DigiAssets\\n" "${INFO}"
            printf "%b from within the web UI. You can enable it by editing the digibyte.conf\\n" "${INDENT}"
            printf "%b file and removing the disablewallet=1 flag.\\n" "${INDENT}"
        fi
        STARTWAIT="yes"
      else
        DGB_WALLET_STATUS="enabled"
        printf "%b %bDigiByte Wallet Status: ENABLED%b\\n"  "${TICK}" "${COL_LIGHT_GREEN}" "${COL_NC}"
      fi
      printf "\\n"
    fi
fi

}

# Install needed packages
install_required_pkgs() {
    if [ "$install_jq" = "yes" ] || [ "$install_sysstat" = "yes" ]; then
      printf "\\n"
      printf "%b Enter your password to install required packages. Press Ctrl-C to cancel.\n" "${INFO}"
      printf "\\n"
    fi
    if [ "$install_jq" = "yes" ]; then
      sudo apt-get --yes install jq
    fi
    if [ "$install_sysstat" = "yes" ]; then
      sudo apt-get --yes install sysstat
    fi
}

# Quit message - this functions runs automatically before exiting
quit_message() {

    kill $bg_cpu_stats_pid
    rm -f "$cpu1_file" "$avg_file"

    tput rmcup   # Restore the previous screen
    stty echo    # Ensure character echoing is turned on
    tput sgr0    # Reset all terminal attributes

    # Enabling line wrapping.
    printf '\e[?7h'

    #Set this so the backup reminder works
    NewInstall=False

    # Ask about a DigiByte Core update, unless the user chose "Don't ask me again" for the version they have installed
    local ask_dgb_update="no"
    if [ "$DGB_UPDATE_AVAILABLE" = "yes" ] && [ "$DGB_VER_LOCAL" != "$DGB_UPGRADE_PROMPT_SKIP_VER" ]; then
        ask_dgb_update="yes"
    fi

    # On quit, if there are updates available, ask the user if they want to install them
    if [ "$ask_dgb_update" = "yes" ] || [ "$DGA_UPDATE_AVAILABLE" = "yes" ] || [ "$DGNT_UPDATE_AVAILABLE" = "yes" ] || [ "$IPFS_UPDATE_AVAILABLE" = "yes" ] && [ "$auto_quit" != true ]; then

      # Install updates now

      printf "\\n"

      # One update or several?
      local update_count=0 them="them"
      for u in "$ask_dgb_update" "$DGNT_UPDATE_AVAILABLE" "$IPFS_UPDATE_AVAILABLE" "$DGA_UPDATE_AVAILABLE"; do
          [ "$u" = "yes" ] && update_count=$((update_count + 1))
      done
      if [ "$update_count" -eq 1 ]; then
          them="it"
          printf "  %b %bThere is a software update available for your DigiNode:%b\\n"  "${TICK}" "${COL_LIGHT_GREEN}" "${COL_NC}"
      else
          printf "  %b %bThere are software updates available for your DigiNode:%b\\n"  "${TICK}" "${COL_LIGHT_GREEN}" "${COL_NC}"
      fi
      printf "\\n"
      if [ "$ask_dgb_update" = "yes" ]; then
          printf "         DigiByte Core v%s  >>  v%s\\n" "$DGB_VER_LOCAL" "$DGB_VER_GITHUB"
      fi
      if [ "$DGNT_UPDATE_AVAILABLE" = "yes" ]; then
          printf "         DigiNode Tools v%s  >>  v%s\\n" "$DGNT_VER_LOCAL" "$DGNT_VER_RELEASE"
      fi
      if [ "$IPFS_UPDATE_AVAILABLE" = "yes" ]; then
          printf "         IPFS Kubo v%s  >>  v%s\\n" "$IPFS_VER_LOCAL" "$IPFS_VER_RELEASE"
      fi
      if [ "$DGA_UPDATE_AVAILABLE" = "yes" ]; then
          printf "         DigiAsset Node v%s  >>  v%s\\n" "$DGA_VER_LOCAL" "$DGA_VER_RELEASE"
      fi
      printf "\\n"

      if [ "$ask_dgb_update" = "yes" ]; then
          printf "         Would you like to install %s now?\\n" "$them"
          printf "         Y = Yes   N = No   D = Don't ask me again to upgrade from DigiByte Core v%s\\n" "$DGB_VER_LOCAL"
          read -n 1 -r -s -p "         Please choose Y, N or D: "
      else
          read -n 1 -r -s -p "         Would you like to install $them now? (Y/N)"
      fi
      printf "\\n"

      if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo
        printf "%b Installing updates...\\n" "${INFO}"
        echo ""

       # Display cursor again
        tput cnorm

        # If the user chose not to be asked about upgrading DigiByte Core, leave it at the version they have
        if [ "$DGB_UPDATE_AVAILABLE" = "yes" ] && [ "$ask_dgb_update" = "no" ] && [ "$DGB_VER_LOCAL" != "" ]; then
            exec curl -sSL setup.diginode.tools | bash -s -- --unattended --statusmonitor --dgbver="$DGB_VER_LOCAL"
        else
            exec curl -sSL setup.diginode.tools | bash -s -- --unattended --statusmonitor
        fi

        updates_installed="yes"

        # Enabling line wrapping.
        printf '\e[?7h'

        exit
      elif [[ $REPLY =~ ^[Dd]$ ]] && [ "$ask_dgb_update" = "yes" ]; then
        DGB_UPGRADE_PROMPT_SKIP_VER="$DGB_VER_LOCAL"
        if grep -q "^DGB_UPGRADE_PROMPT_SKIP_VER=" $DGNT_SETTINGS_FILE; then
            sed -i -e "/^DGB_UPGRADE_PROMPT_SKIP_VER=/s|.*|DGB_UPGRADE_PROMPT_SKIP_VER=\"$DGB_UPGRADE_PROMPT_SKIP_VER\"|" $DGNT_SETTINGS_FILE
        else
            echo "DGB_UPGRADE_PROMPT_SKIP_VER=\"$DGB_UPGRADE_PROMPT_SKIP_VER\"" >> $DGNT_SETTINGS_FILE
        fi
        printf "\\n"
        printf "  %b DigiNode Dashboard won't ask you again to upgrade from DigiByte Core v%s.\\n" "${INFO}" "$DGB_VER_LOCAL"
        printf "      To upgrade DigiByte Core, run 'diginode-setup' and choose Update.\\n"
        updates_installed="no"
      else
        updates_installed="no"
      fi
      printf "\\n"

      # Display the sponsor link and donation QR code (every time you quit)
      if [ "$updates_installed" = "no" ]; then
        donation_qrcode
      fi

      #Share backup reminder
      backup_reminder

      # Display reminder that you can manually specify the location of the DigiByte install folder
      exit_locate_digibyte_reminder


  # No updates to ask about: display the sponsor link and donation QR code (every time you quit)
  else
      printf "\\n"

      #Display donation QR code
      donation_qrcode

      #Share backup reminder
      backup_reminder

      # Display reminder that you can manually specify the location of the DigiByte install folder
      exit_locate_digibyte_reminder

      printf "\\n"
  fi

# Remind the user if a restart is needed to finish installing system updates (e.g. a new Linux kernel)
if [ -x /usr/local/sbin/diginode-reboot ]; then
    /usr/local/sbin/diginode-reboot --status
fi

# Warn if the Raspberry Pi is short of power, too hot, or has limited its USB power
if [ -x /usr/local/sbin/diginode-pi ]; then
    /usr/local/sbin/diginode-pi --status
fi

# A newer version of the operating system is available (checked daily, shown on the OS row). DigiNode Tools can't
# upgrade the OS, so just advise how, for each OS that is checked
if [ "$OS_NEW_VERSION" != "" ] && [ "$OS_NEW_VERSION_FOR" = "$OS_VERSION_ID" ]; then
    os_family="" os_current="$OS_VERSION_ID${OS_CODENAME:+ ($OS_CODENAME)}"
    case "$OS_ID" in
        raspios) os_family="Raspberry Pi OS" ;;
        ubuntu) os_family="Ubuntu"; os_current="$OS_VERSION_ID" ;;
        debian) os_family="Debian" ;;
    esac
    if [ "$os_family" != "" ]; then
        printf "  %b A new version of %s is available: %b%s%b\\n" "${INFO}" "$os_family" "${txtbld}" "$OS_NEW_VERSION" "${txtrst}"
        printf "        You're running %s. DigiNode Tools can't upgrade your\\n" "$os_current"
        case "$OS_ID" in
            raspios)
                printf "        operating system for you, so please plan to move to it when you can.\\n"
                printf "        Raspberry Pi recommends a fresh install rather than upgrading.\\n"
                printf "        Back up your DigiByte wallet first.\\n"
                ;;
            ubuntu)
                printf "        operating system for you, so please upgrade it when you can.\\n"
                printf "        Back up your DigiByte wallet first, then run: %bsudo do-release-upgrade%b\\n" "${txtbld}" "${txtrst}"
                ;;
            debian)
                printf "        operating system for you, so please upgrade it when you can.\\n"
                printf "        Back up your DigiByte wallet first, then follow Debian's guide:\\n"
                printf "        https://www.debian.org/releases/stable/releasenotes\\n"
                ;;
        esac
        printf "\\n"
    fi
fi

if [ "$auto_quit" = true ]; then
    echo ""
    printf "%b DigiNode Dashboard quit automatically as it was left running\\n" "${INFO}"
    printf "%b for more than $SM_AUTO_QUIT minutes. You can increase the auto-quit duration\\n" "${INDENT}"
    printf "%b by changing the SM_AUTO_QUIT value in diginode.settings\\n" "${INDENT}"
    echo ""
    printf "%b To edit it: ${txtbld}diginode --settings${txtrst}\\n" "${INDENT}"
    echo ""
fi

# Display cursor again
tput cnorm

# Showing the cursor.
printf '\e[?25h'

# Enabling line wrapping.
printf '\e[?7h'

}

exit_locate_digibyte_reminder() {

if [ "$DGB_STATUS" = "not_detected" ]; then # Only display if digibyted is NOT running
    printf "  %b %bNote: A DigiByte Node could not be detected. %b\\n"  "${INFO}" "${COL_LIGHT_GREEN}" "${COL_NC}"
    printf "\\n"
    printf "%b If your system is already running a DigiByte Node, use the --locatedgb flag\\n" "${INDENT}"
    printf "%b to manually set the location of the DigiByte Core install folder.\\n" "${INDENT}"
    printf "\\n"
    printf "%b i.e. Enter: ${txtbld}diginode --locatedgb${txtrst}\\n" "${INDENT}"
    printf "\\n"          
fi


}

startup_waitpause() {

# Optionally require a key press to continue, or a long 5 second pause. Otherwise wait 3 seconds before starting monitoring. 

if [ "$STARTPAUSE" = "yes" ]; then
  echo ""
  read -n 1 -s -r -p "      < Press any key to continue >"
fi

}

firstrun_monitor_configs() {

# If this is the first time running the Dashboard, set the variables that update periodically
if [ "$DGNT_MONITOR_FIRST_RUN" = "" ]; then

    printf "%b First time running DigiNode Dashboard. Performing initial setup...\\n" "${INFO}"

    # Log date of Dashboard first run to diginode.settings
    str="Logging date of first run to diginode.settings file..."
    printf "  %b %s" "${INFO}" "${str}"
    DGNT_MONITOR_FIRST_RUN=$(date)
    sed -i -e "/^DGNT_MONITOR_FIRST_RUN=/s|.*|DGNT_MONITOR_FIRST_RUN=\"$DGNT_MONITOR_FIRST_RUN\"|" $DGNT_SETTINGS_FILE
    printf "  %b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"

    # When the user quits, enable showing a donation plea
    DONATION_PLEA="YES"
    sed -i -e "/^DONATION_PLEA=/s|.*|DONATION_PLEA=$DONATION_PLEA|" $DGNT_SETTINGS_FILE

    printf "\\n"

fi

}

firstrun_dganode_configs() {

  # Set DigiAssets Node version veriables (if it is has just been installed)
  if [ "$DGA_STATUS" = "running" ] && [ "$DGA_FIRST_RUN" = ""  ]; then
      printf "%b First time running DigiAssets Node. Performing initial setup...\\n" "${INFO}"

    # Next let's try and get the minor version, which may or may not be available yet
    # If DigiAsset Node is running we can get it directly from the web server

      DGA_VER_MNR_LOCAL_QUERY=$(curl --max-time 4 localhost:8090/api/version/list.json 2>/dev/null | jq .current | sed 's/"//g')
      if [ "$DGA_VER_MNR_LOCAL_QUERY" = "NA" ]; then
          # This is a beta so the minor version doesn't exist
          DGA_VER_MNR_LOCAL="beta"
          str="Current Version:"
          printf "%b %s" "${INFO}" "${str}"
          sed -i -e "/^DGA_VER_MNR_LOCAL=/s|.*|DGA_VER_MNR_LOCAL=\"$DGA_VER_MNR_LOCAL\"|" $DGNT_SETTINGS_FILE
          printf "%b%b %s DigiAsset Node v${DGA_VER_MJR_LOCAL} beta\\n" "${OVER}" "${INFO}" "${str}"
      elif [ "$DGA_VER_MNR_LOCAL_QUERY" != "" ]; then
          DGA_VER_MNR_LOCAL=$DGA_VER_MNR_LOCAL_QUERY
          str="Current Version:"
          printf "%b %s" "${INFO}" "${str}"
          sed -i -e "/^DGA_VER_MNR_LOCAL=/s|.*|DGA_VER_MNR_LOCAL=\"$DGA_VER_MNR_LOCAL\"|" $DGNT_SETTINGS_FILE
          printf "%b%b %s DigiAsset Node v${DGA_VER_MNR_LOCAL}\\n" "${OVER}" "${INFO}" "${str}"
      else
          DGA_VER_MNR_LOCAL=""
          str="Current Version:"
          printf "%b %s" "${INFO}" "${str}"
          printf "%b%b %s DigiAsset Node v${DGA_VER_MJR_LOCAL}\\n" "${OVER}" "${INFO}" "${str}"
      fi

      # Now we can update the main DGA_VER_LOCAL variable with the current version (major or minor depending on what was found)
      if [ "$DGA_VER_MNR_LOCAL" = "beta" ]; then
          DGA_VER_LOCAL="$DGA_VER_MJR_LOCAL beta"  # e.g. DigiAsset Node v3 beta
      elif [ "$DGA_VER_MNR_LOCAL" = "" ]; then
          DGA_VER_LOCAL="$DGA_VER_MJR_LOCAL"       # e.g. DigiAsset Node v3
      elif [ "$DGA_VER_MNR_LOCAL" != "" ]; then
          DGA_VER_LOCAL="$DGA_VER_MNR_LOCAL"       # e.g. DigiAsset Node v3.2
      fi

      str="Storing DigiAsset Node variables in settings file..."
      printf "%b %s" "${INFO}" "${str}"
      sed -i -e "/^DGA_VER_LOCAL=/s|.*|DGA_VER_LOCAL=\"$DGA_VER_LOCAL\"|" $DGNT_SETTINGS_FILE

      IPFS_VER_LOCAL=$(ipfs --version 2>/dev/null | cut -d' ' -f3)
      sed -i -e "/^IPFS_VER_LOCAL=/s|.*|IPFS_VER_LOCAL=\"$IPFS_VER_LOCAL\"|" $DGNT_SETTINGS_FILE

      # Get the local version number of NodeJS (this will also tell us if it is installed)
      NODEJS_VER_LOCAL=$(nodejs --version 2>/dev/null | sed 's/v//g')
      # Later versions use purely the 'node --version' command, (rather than nodejs)
      if [ "$NODEJS_VER_LOCAL" = "" ]; then
          NODEJS_VER_LOCAL=$(node -v 2>/dev/null | sed 's/v//g')
      fi
      sed -i -e "/^NODEJS_VER_LOCAL=/s|.*|NODEJS_VER_LOCAL=\"$NODEJS_VER_LOCAL\"|" $DGNT_SETTINGS_FILE

      DGA_FIRST_RUN=$(date)
      sed -i -e "/^DGA_FIRST_RUN=/s|.*|DGA_FIRST_RUN=\"$DGA_FIRST_RUN\"|" $DGNT_SETTINGS_FILE
      printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"

      printf "\\n"

  fi

}

# Cleans the DigiByte Core startup messages of strange characters (e.g. ellipsis) that mess up the position of the right side border
# One frame of the spinner shown while a DigiByte node is starting up or busy. Usage: dgb_spinner_frame <0-3>
dgb_spinner_frame() {
    case "$1" in
        0) printf "[%s◜ %s]" "${txtbwht}" "${txtrst}";;
        1) printf "[%s ◝%s]" "${txtbwht}" "${txtrst}";;
        2) printf "[%s ◞%s]" "${txtbwht}" "${txtrst}";;
        *) printf "[%s◟ %s]" "${txtbwht}" "${txtrst}";;
    esac
}

clean_dgb_error_msg() {

    # If the node didn't answer in time, it is running but busy (digibyte-cli reports "timeout reached")
    if [[ "$is_dgb_live_query" == *"timeout reached"* ]]; then
        DGB_ERROR_MSG="Busy - waiting for it to respond..."
    fi
    if [[ "$is_dgb2_live_query" == *"timeout reached"* ]]; then
        DGB2_ERROR_MSG="Busy - waiting for it to respond..."
    fi

    # Replace single elipsis charcter with three dots
    DGB_ERROR_MSG="${DGB_ERROR_MSG/…/...}"

    # Replace single elipsis charcter with three dots
    DGB2_ERROR_MSG="${DGB2_ERROR_MSG/…/...}"
}


# displays the current DigiByte Core listening port
display_listening_port() {
if [ "$DGB_STATUS" = "running" ] || [ "$DGB_STATUS" = "startingup" ]; then # Only show listening port if DigiByte Node is running or starting up
    if [ "$DGB_CONNECTIONS" = "" ]; then
        DGB_CONNECTIONS=0
    fi
    if [ "${DGB_CONNECTIONS:-0}" -le 8 ] && [ "$DGB_NETWORK_CURRENT" != "REGTEST" ]; then # Only show if connection count is less or equal to 8 since it is clearly working with a higher count
        printf "  ╠════════════════╬════════════════════════════════════════════════════╣\\n"
        if grep -q ^"upnp=1" $DGB_CONF_FILE; then
            printf "  ║ DGB PORT       ║  " && printf "%-26s %24s %-4s\n" "Listening Port: ${txtbylw}${DGB_LISTEN_PORT}${txtrst}" "[ UPnP: Enabled" "]  ║"
        else
            printf "  ║ DGB PORT       ║  " && printf "%-26s %24s %-4s\n" "Listening Port: ${txtbylw}${DGB_LISTEN_PORT}${txtrst}" "[ UPnP: Disabled" "]  ║"
        fi
    fi
fi

}


# Read one value from an answer from digibyte-cli into REPLY (empty if it isn't there), without jq. jq takes about
# 0.1 seconds to start on a Raspberry Pi, and the Dashboard reads several values from each node every second, so using
# jq made each refresh take well over a second. Only for values at the top level of the answer (numbers, true/false
# and simple strings): it finds the first "<key>": in the text.
#
# Usage: dgb_json_get "$json" <key>    (e.g. dgb_json_get "$mempool" size; echo "$REPLY")
dgb_json_get() {
    REPLY=""
    local re="\"$2\":[[:space:]]*(\"([^\"]*)\"|[-+.eE0-9]+|true|false)"
    if [[ $1 =~ $re ]]; then
        REPLY=${BASH_REMATCH[1]}
        if [[ $REPLY == \"* ]]; then REPLY=${BASH_REMATCH[2]}; fi
    fi
}


# Get a DigiByte node's peer counts, without jq: sets DGB_PEERS_TOTAL, DGB_PEERS_IN_COUNT and DGB_PEERS_OUT_COUNT
# (empty if the node doesn't answer). One getnetworkinfo call gives all three on DigiByte Core v8.22 and later; older
# versions don't have connections_in/out, so their peers are counted from getpeerinfo instead.
#
# Usage: get_dgb_peer_counts [-testnet]
get_dgb_peer_counts() {
    local info peers
    DGB_PEERS_TOTAL=""; DGB_PEERS_IN_COUNT=""; DGB_PEERS_OUT_COUNT=""
    info=$(dgb_cli "$@" getnetworkinfo 2>/dev/null)
    dgb_json_get "$info" connections;     DGB_PEERS_TOTAL=$REPLY
    dgb_json_get "$info" connections_in;  DGB_PEERS_IN_COUNT=$REPLY
    dgb_json_get "$info" connections_out; DGB_PEERS_OUT_COUNT=$REPLY
    if [ -n "$DGB_PEERS_TOTAL" ] && [ -z "$DGB_PEERS_IN_COUNT" ]; then
        peers=$(dgb_cli "$@" getpeerinfo 2>/dev/null)
        DGB_PEERS_IN_COUNT=$(grep -c '"inbound": *true' <<< "$peers")
        DGB_PEERS_OUT_COUNT=$(grep -c '"inbound": *false' <<< "$peers")
    fi
}


# A node's uptime and when it started: sets <prefix>_uptime (e.g. "8 days 18 hours 04 minutes 59 seconds"),
# <prefix>_uptime_seconds, <prefix>_online_since and <prefix>_start_time.
#
# DigiByte Core counts its uptime in whole seconds from the moment it started, so its count ticks over at a different
# point in each second from the Dashboard's clock - asking it every second could now and then show the same number twice
# and then jump by two. Instead, the node is asked when it started (every 10 seconds, to notice a restart; a change of
# 2 seconds or less is ignored, as its answer is rounded), and the uptime is worked out from the time on the Dashboard's
# clock in this frame, so the two always tick together.
#
# Usage: get_dgb_node_uptime <dgb|dgb2> [-testnet]
get_dgb_node_uptime() {
    local prefix=$1; shift
    local start_var="${prefix}_start_time" checked_var="${prefix}_start_checked"
    local start=${!start_var} up new secs
    if [ -z "$start" ] || [ $(( TIME_NOW_UNIX - ${!checked_var:-0} )) -ge 10 ]; then
        up=$(dgb_cli "$@" uptime 2>/dev/null)
        if [[ $up =~ ^[0-9]+$ ]]; then
            new=$(( TIME_NOW_UNIX - up ))
            if [ -z "$start" ] || [ $(( new - start )) -gt 2 ] || [ $(( start - new )) -gt 2 ]; then
                start=$new
            fi
            printf -v "$checked_var" '%s' "$TIME_NOW_UNIX"
        fi
    fi
    printf -v "$start_var" '%s' "$start"
    if [ -z "$start" ]; then
        printf -v "${prefix}_uptime" '%s' ""
        printf -v "${prefix}_uptime_seconds" '%s' ""
        printf -v "${prefix}_online_since" '%s' ""
        return
    fi
    secs=$(( ${dash_shown_at:-$TIME_NOW_UNIX} - start ))
    [ "$secs" -lt 0 ] && secs=0
    printf -v "${prefix}_uptime_seconds" '%s' "$secs"
    printf -v "${prefix}_uptime" '%d days %02d hours %02d minutes %02d seconds' \
        $(( secs / 86400 )) $(( secs % 86400 / 3600 )) $(( secs % 3600 / 60 )) $(( secs % 60 ))
    if [ -n "$EPOCHSECONDS" ]; then
        TZ=UTC printf -v "${prefix}_online_since" '%(%H:%M %d %b %Y %Z)T' "$start"
    else
        printf -v "${prefix}_online_since" '%s' "$(date -ud "@$start" +"%H:%M %d %b %Y %Z")"
    fi
}


# Is one of a node's wallets being rescanned? Sets DGB_RESCAN_Q_PROGRESS (0 to 1), _WALLET and _SECS (empty if none).
# Asks each loaded wallet with a short time limit, so a busy node can't hold up the Dashboard.
#
# Usage: get_dgb_wallet_rescan [-testnet]
get_dgb_wallet_rescan() {
    DGB_RESCAN_Q_PROGRESS=""; DGB_RESCAN_Q_WALLET=""; DGB_RESCAN_Q_SECS=""
    local wallets info rest name scan re_name='"([^"]*)"' re_scan='"scanning":[[:space:]]*\{([^}]*)\}'
    wallets=$($DGB_CLI -rpcclienttimeout=2 "$@" listwallets 2>/dev/null) || return
    rest=$wallets
    while [[ $rest =~ $re_name ]]; do
        name=${BASH_REMATCH[1]}
        rest=${rest#*\"$name\"}
        info=$($DGB_CLI -rpcclienttimeout=2 "$@" -rpcwallet="$name" getwalletinfo 2>/dev/null)
        if [[ $info =~ $re_scan ]]; then
            scan=${BASH_REMATCH[1]}
            dgb_json_get "$scan" progress; DGB_RESCAN_Q_PROGRESS=$REPLY
            dgb_json_get "$scan" duration; DGB_RESCAN_Q_SECS=$REPLY
            DGB_RESCAN_Q_WALLET=${name:-default}
            return
        fi
    done
}


# Is a node building one of its indexes? Sets DGB_INDEX_Q_NAME and DGB_INDEX_Q_HEIGHT for the first index that isn't
# synced (empty if they all are).
#
# Usage: get_dgb_index_build [-testnet]
get_dgb_index_build() {
    DGB_INDEX_Q_NAME=""; DGB_INDEX_Q_HEIGHT=""
    local info re='"([^"]+)":[[:space:]]*\{[[:space:]]*"synced":[[:space:]]*false,[[:space:]]*"best_block_height":[[:space:]]*([0-9]+)'
    info=$($DGB_CLI -rpcclienttimeout=2 "$@" getindexinfo 2>/dev/null) || return
    if [[ $info =~ $re ]]; then
        DGB_INDEX_Q_NAME=${BASH_REMATCH[1]}
        DGB_INDEX_Q_HEIGHT=${BASH_REMATCH[2]}
    fi
}


# Get a node's onion (Tor) address into REPLY, without jq: the first .onion address in getnetworkinfo's localaddresses
# (empty if it has none, or the node doesn't answer).
#
# Usage: get_dgb_onion_address [-testnet]
get_dgb_onion_address() {
    local info re='"address":[[:space:]]*"([a-z2-7]+\.onion)"'
    info=$(dgb_cli "$@" getnetworkinfo 2>/dev/null)
    REPLY=""
    if [[ $info =~ $re ]]; then REPLY=${BASH_REMATCH[1]}; fi
}


# Get a node's mempool, without jq: sets DGB_MEMPOOL_Q_LOADED, _TXES, _BYTES and _TOTALFEE (the fee without trailing
# zeros, e.g. 0.0012, or 0 - as the Dashboard showed it before).
#
# Usage: get_dgb_mempool [-testnet]
get_dgb_mempool() {
    local info
    info=$(dgb_cli "$@" getmempoolinfo 2>/dev/null)
    dgb_json_get "$info" loaded;    DGB_MEMPOOL_Q_LOADED=$REPLY
    dgb_json_get "$info" size;      DGB_MEMPOOL_Q_TXES=$REPLY
    dgb_json_get "$info" bytes;     DGB_MEMPOOL_Q_BYTES=$REPLY
    dgb_json_get "$info" total_fee; DGB_MEMPOOL_Q_TOTALFEE=$REPLY
    if [[ $DGB_MEMPOOL_Q_TOTALFEE == *.* ]]; then
        while [[ $DGB_MEMPOOL_Q_TOTALFEE == *0 ]]; do DGB_MEMPOOL_Q_TOTALFEE=${DGB_MEMPOOL_Q_TOTALFEE%0}; done
        DGB_MEMPOOL_Q_TOTALFEE=${DGB_MEMPOOL_Q_TOTALFEE%.}
    fi
}


# A rough estimate of how long a node's sync has left, in REPLY (e.g. "3 days left"; empty if not known yet).
# Every minute it notes how far the sync has got, keeping the last 16 notes (about 15 minutes), and works out the time
# left from the speed over that time - once there are at least 10 minutes of notes, and only while it is moving. The
# notes start again when the stage changes (headers / blocks). Rounded, as the speed varies: days, hours or minutes.
#
# Usage: dgb_sync_eta <dgb|dgb2> <stage (e.g. headers or blocks)> <how far it has got> <where it finishes>
#        (whole numbers, e.g. headers and the network's height, or the sync progress in millionths of a % and 100000000)
dgb_sync_eta() {
    local p=$1 stage=$2 now_val=$3 target=$4
    local stage_var="${p}_eta_stage" times_var="${p}_eta_times" vals_var="${p}_eta_vals" at_var="${p}_eta_at"
    REPLY=""
    [[ "$now_val" =~ ^[0-9]+$ && "$target" =~ ^[0-9]+$ ]] || return 0
    local now=${EPOCHSECONDS:-$(date +%s)}
    if [ "${!stage_var}" != "$stage" ]; then
        printf -v "$stage_var" '%s' "$stage"; printf -v "$times_var" '%s' ""; printf -v "$vals_var" '%s' ""; printf -v "$at_var" '%s' "0"
    fi
    # A note every minute (the latest 16 kept)
    if [ $(( now - ${!at_var:-0} )) -ge 60 ]; then
        printf -v "$at_var" '%s' "$now"
        local -a t v
        read -r -a t <<< "${!times_var} $now"
        read -r -a v <<< "${!vals_var} $now_val"
        [ "${#t[@]}" -gt 16 ] && { t=("${t[@]: -16}"); v=("${v[@]: -16}"); }
        printf -v "$times_var" '%s' "${t[*]}"; printf -v "$vals_var" '%s' "${v[*]}"
    fi
    # Speed since the oldest note (at least 10 minutes ago)
    local -a t0 v0
    read -r -a t0 <<< "${!times_var}"; read -r -a v0 <<< "${!vals_var}"
    [ "${#t0[@]}" -ge 2 ] || return 0
    local secs=$(( now - t0[0] )) done_since=$(( now_val - v0[0] )) left=$(( target - now_val ))
    [ "$secs" -ge 600 ] && [ "$done_since" -gt 0 ] && [ "$left" -gt 0 ] || return 0
    local eta=$(( left * secs / done_since ))
    local days=$(( (eta + 43200) / 86400 )) hours=$(( (eta + 1800) / 3600 )) minutes=$(( (eta + 30) / 60 ))
    if [ "$days" -ge 2 ]; then REPLY="$days days left"
    elif [ "$hours" -ge 24 ]; then REPLY="1 day left"
    elif [ "$hours" -ge 2 ]; then REPLY="$hours hrs left"
    elif [ "$minutes" -ge 60 ]; then REPLY="1 hr left"
    elif [ "$minutes" -ge 2 ]; then REPLY="$minutes mins left"
    elif [ "$eta" -ge 30 ]; then REPLY="1 min left"
    else REPLY="<1 min left"
    fi
}


# Was the node started to reindex (-reindex or -reindex-chainstate on its command line)? REPLY = YES or NO. Reads the
# node's process number from its .pid file and its command line from /proc - all within bash, no program started.
#
# Usage: dgb_is_reindexing <the node's .pid file>
dgb_is_reindexing() {
    REPLY="NO"
    local pid arg
    [ -r "$1" ] && read -r pid < "$1" 2>/dev/null
    [[ "$pid" =~ ^[0-9]+$ ]] && [ -r "/proc/$pid/cmdline" ] || return 0
    while IFS= read -r -d '' arg; do
        [[ "$arg" == -reindex* ]] && { REPLY="YES"; return 0; }
    done < "/proc/$pid/cmdline"
}


# The network's height (number of blocks), as the node's peers report it: the median of their starting heights, so one
# wrong or dishonest peer can't change it. Prints nothing if no peer reports one.
#
# Usage: get_dgb_network_height [-testnet]
get_dgb_network_height() {
    dgb_cli "$@" getpeerinfo 2>/dev/null | awk -F: '/"startingheight"/ { h = $2 + 0; if (h > 0) v[n++] = h }
        END {
            if (n == 0) exit
            for (i = 1; i < n; i++) { x = v[i]; j = i - 1; while (j >= 0 && v[j] > x) { v[j + 1] = v[j]; j-- } v[j + 1] = x }
            print v[int(n / 2)]
        }'
}


# Get a DigiByte node's sync progress as a value from 0 to 1, with 8 decimal places (empty if the node doesn't answer).
#
# Usage: get_dgb_sync_value [-testnet]
#
# Mainnet, regtest and signet use verificationprogress. On testnet26 that is always ~1.0, even while syncing, because
# DigiByte Core has no testnet transaction data to estimate from (https://github.com/DigiByte-Core/digibyte/issues/461),
# so testnet uses blocks/headers instead. On mainnet and testnet, the value stays below 1 until the node itself says
# it has finished its initial block download. (printf turns very small values like 1.8e-07, seen at the start of a
# sync, into a plain decimal.)
get_dgb_sync_value() {
    # DGB_SYNC_NETWORK_HEIGHT (optional, set by the caller): the network's height from the node's peers (see
    # get_dgb_network_height). On testnet, while syncing, the progress is blocks / the higher of that and the headers -
    # the node's headers are still arriving at the start of a sync, so on their own they make it look further on.
    local info chain blocks headers progress ibd
    info=$(dgb_cli "$@" getblockchaininfo 2>/dev/null)
    [ -z "$info" ] && return
    dgb_json_get "$info" chain;                chain=$REPLY
    dgb_json_get "$info" blocks;               blocks=$REPLY
    dgb_json_get "$info" headers;              headers=$REPLY
    dgb_json_get "$info" verificationprogress; progress=$REPLY
    dgb_json_get "$info" initialblockdownload; ibd=$REPLY
    awk -v chain="$chain" -v blocks="$blocks" -v headers="$headers" -v network="${DGB_SYNC_NETWORK_HEIGHT:-0}" -v showheaders="${DGB_SYNC_SHOW_HEADERS:-NO}" -v progress="$progress" -v ibd="$ibd" 'BEGIN {
        if (chain == "test") {
            if (ibd == "false") v = 1
            else {
                target = headers + 0
                if (network + 0 > target) target = network + 0
                if (target > 0) v = (blocks + 0) / target
                else v = 0
            }
        } else {
            if (progress == "") exit
            v = progress + 0
        }
        if ((chain == "main" || chain == "test") && ibd == "true" && v > 0.9999) v = 0.9999
        printf "%.8f", v
        if (showheaders == "YES") printf " %d", headers + 0
    }'
}


# Check for a DigiByte Core update. Only versions that have been verified for this DigiNode (i.e. their SHA256
# hash has been published for this update group and CPU architecture) are offered, so the user is never told
# about an update they can't install yet.
check_digibyte_update() {

    # Look for the latest pre-release if one is currently being used, otherwise the latest release
    if [ "$DGB_PRERELEASE" = "YES" ]; then
        get_dgb_installable_version prerelease refresh
    else
        get_dgb_installable_version release refresh
    fi

    # If we couldn't check (e.g. the Internet is down), keep the version we already know about
    if [ "$DGB_INSTALLABLE_STATUS" = "ok" ]; then
        save_dgb_installable_version
        DGB_VER_GITHUB=$DGB_INSTALLABLE_VER
    fi

    # Compare current DigiByte Core version with the verified version to know if there is a new version available
    dgb_update_status=$(is_dgb_newer_version "$DGB_VER_LOCAL" "$DGB_VER_GITHUB")
    if [ "$dgb_update_status" = "update_available" ]; then
        DGB_VER_LOCAL_CHECK_FREQ="10secs"
        sed -i -e "/^DGB_VER_LOCAL_CHECK_FREQ=/s|.*|DGB_VER_LOCAL_CHECK_FREQ=\"$DGB_VER_LOCAL_CHECK_FREQ\"|" $DGNT_SETTINGS_FILE
        DGB_UPDATE_AVAILABLE="yes"
    else
        DGB_UPDATE_AVAILABLE="no"
    fi

}

# Function to gather CPU stats in the background
# Background job, started by the Dashboard: measures each core's usage over one second, again and again, so the CPU USAGE
# row has a fresh figure every second. It stops by itself as soon as the Dashboard is no longer running ($$ is the
# Dashboard's own process; kill -0 only checks it exists, and is part of bash), so it can never be left behind.
get_cpu_stats() {
    local dashboard_pid=$$
    while kill -0 "$dashboard_pid" 2>/dev/null; do
        # One awk works out every core's usage (rounded to a whole %); the rest is done in bash, so no programs are
        # started for each core
        stats=$(mpstat -P ALL 1 1 | awk '/Average:/ && $2 ~ /[0-9]/ {printf "%s %.0f\n", $2, 100-$NF}')

        # Each core's usage as a list (e.g. "25 35 26 33") and the average across all cores
        num_cores=0
        total_usage=0
        core_usages=""
        while read -r core usage; do
            [ -z "$core" ] && continue
            num_cores=$((num_cores + 1))
            total_usage=$((total_usage + usage))
            core_usages+="${usage} "
        done <<< "$stats"

        average_usage=0
        [ "$num_cores" -gt 0 ] && average_usage=$((total_usage / num_cores))

        echo "${core_usages% }" > "$cpu1_file"
        echo "$average_usage" > "$avg_file"
    done
}

pre_loop() {

    printf " =============== Performing Startup Checks ==============================\\n\\n"
    # ===============================================================================

    # Setup loopcounter - used for debugging
    loopcounter=0
    auto_quit_counter=$(date +%s)

    # Set timenow variable with the current UTC time
    TIME_NOW=$(date -u +"%A, %d %B %Y %H:%M:%S %Z")
    TIME_NOW_UNIX=$(date +%s)

    # Check timers in case they have been tampered with, and repair if necessary

    if [ "$SAVED_TIME_10SEC" = "" ]; then
        str="Repairing 10 Second timer..."
        printf "%b %s" "${INFO}" "${str}"
        # set 10 sec timer and save to settings file
        SAVED_TIME_10SEC="$(date +%s)"
        sed -i -e "/^SAVED_TIME_10SEC=/s|.*|SAVED_TIME_10SEC=\"$(date +%s)\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    fi
    if [ "$SAVED_TIME_1MIN" = "" ]; then
        str="Repairing 1 Minute timer..."
        printf "%b %s" "${INFO}" "${str}"
        # set 1 min timer and save to settings file
        SAVED_TIME_1MIN="$(date +%s)"
        sed -i -e "/^SAVED_TIME_1MIN=/s|.*|SAVED_TIME_1MIN=\"$(date +%s)\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    fi
    if [ "$SAVED_TIME_15MIN" = "" ]; then
        str="Repairing 15 Minute timer..."
        printf "%b %s" "${INFO}" "${str}"
        # set 15 min timer and save to settings file
        SAVED_TIME_15MIN="$(date +%s)"
        sed -i -e "/^SAVED_TIME_15MIN=/s|.*|SAVED_TIME_15MIN=\"$(date +%s)\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    fi
    if [ "$SAVED_TIME_1DAY" = "" ]; then
        str="Repairing 1 Day timer..."
        printf "%b %s" "${INFO}" "${str}"
        # set 15 min timer and save to settings file
        SAVED_TIME_1DAY="$(date +%s)"
        sed -i -e "/^SAVED_TIME_1DAY=/s|.*|SAVED_TIME_1DAY=\"$(date +%s)\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    fi
    if [ "$SAVED_TIME_1WEEK" = "" ]; then
        str="Repairing 1 Week timer..."
        printf "%b %s" "${INFO}" "${str}"
        # set 1 week timer and save to settings file
        SAVED_TIME_1WEEK="$(date +%s)"
        sed -i -e "/^SAVED_TIME_1WEEK=/s|.*|SAVED_TIME_1WEEK=\"$(date +%s)\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    fi


    # update external IP address and save to settings file
    if [ "$IP4_EXTERNAL" = "" ]; then
        str="Looking up IP4 external address..."
        printf "%b %s" "${INFO}" "${str}"
        IP4_EXTERNAL_QUERY=$(dig @resolver4.opendns.com myip.opendns.com +short 2>/dev/null)
        if [ $IP4_EXTERNAL_QUERY != "" ]; then
            IP4_EXTERNAL=$IP4_EXTERNAL_QUERY
            sed -i -e "/^IP4_EXTERNAL=/s|.*|IP4_EXTERNAL=\"$IP4_EXTERNAL\"|" $DGNT_SETTINGS_FILE
            printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
        else
            IP4_EXTERNAL="OFFLINE"
            sed -i -e "/^IP4_EXTERNAL=/s|.*|IP4_EXTERNAL=\"OFFLINE\"|" $DGNT_SETTINGS_FILE
            printf "%b%b %s Offline!\\n" "${OVER}" "${CROSS}" "${str}"
        fi
    fi

    # update internal IP address and save to settings file
    str="Looking up IP4 internal address..."
    printf "%b %s" "${INFO}" "${str}"
    IP4_INTERNAL_QUERY=$(ip a | grep -Eo 'inet (addr:)?([0-9]*\.){3}[0-9]*' | grep -Eo '([0-9]*\.){3}[0-9]*' | grep -v '127.0.0.1' | head -n 1)
    if [ "$IP4_INTERNAL_QUERY" != "" ]; then
        IP4_INTERNAL=$IP4_INTERNAL_QUERY
        sed -i -e "/^IP4_INTERNAL=/s|.*|IP4_INTERNAL=\"$IP4_INTERNAL\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    else
        IP4_INTERNAL="OFFLINE"
        sed -i -e "/^IP4_INTERNAL=/s|.*|IP4_INTERNAL=\"OFFLINE\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Offline!\\n" "${OVER}" "${CROSS}" "${str}"
    fi


    # update IP6 link-local address and save to settings file
    str="Looking up IP6 link-local address..."
    printf "%b %s" "${INFO}" "${str}"
    IP6_LINKLOCAL_QUERY=$(ip -6 addr show | grep 'inet6 fe80:' | awk '{print $2}' | cut -d/ -f1 | head -n 1)
    if [ "$IP6_LINKLOCAL_QUERY" != "" ]; then
        IP6_LINKLOCAL=$IP6_LINKLOCAL_QUERY
        sed -i -e "/^IP6_LINKLOCAL=/s|.*|IP6_LINKLOCAL=\"$IP6_LINKLOCAL\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    else
        IP6_LINKLOCAL=""
        sed -i -e "/^IP6_LINKLOCAL=/s|.*|IP6_LINKLOCAL=\"\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Not Available!\\n" "${OVER}" "${CROSS}" "${str}"
    fi

    # update IP6 ULA address and save to settings file
    str="Looking up IP6 unique local address (ULA) address..."
    printf "%b %s" "${INFO}" "${str}"
    IP6_ULA_QUERY=$(ip -6 addr show | grep -E 'inet6 fd[0-9a-f]{2}:' | awk '{print $2}' | cut -d/ -f1 | head -n 1)
    if [ "$IP6_ULA_QUERY" != "" ]; then
        IP6_ULA=$IP6_ULA_QUERY
        sed -i -e "/^IP6_ULA=/s|.*|IP6_ULA=\"$IP6_ULA\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    else
        IP6_ULA=""
        sed -i -e "/^IP6_ULA=/s|.*|IP6_ULA=\"\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Not Available!\\n" "${OVER}" "${CROSS}" "${str}"
    fi

    # update IP6 GUA address and save to settings file
    str="Looking up IP6 global unicast address (GUA) address..."
    printf "%b %s" "${INFO}" "${str}"
    IP6_GUA_QUERY=$(ip -6 addr show scope global | grep -Eo 'inet6 ([a-f0-9:]+)' | awk '{print $2}' | head -n 1)
    if [ "$IP6_GUA_QUERY" != "" ]; then
        IP6_GUA=$IP6_GUA_QUERY
        sed -i -e "/^IP6_GUA=/s|.*|IP6_GUA=\"$IP6_GUA\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    else
        IP6_GUA=""
        sed -i -e "/^IP6_GUA=/s|.*|IP6_GUA=\"\"|" $DGNT_SETTINGS_FILE
        printf "%b%b %s Not Available!\\n" "${OVER}" "${CROSS}" "${str}"
    fi

    # update IP6 public address and save to settings file (sometimes this is different from GUA)
    if [ "$IP6_EXTERNAL" = "" ]; then
        str="Looking up IP6 public address..."
        printf "  %b %s" "${INFO}" "${str}"
        IP6_EXTERNAL_QUERY=$(curl -6 --max-time 4 -sfL icanhazip.com)
        if [ "$IP6_EXTERNAL_QUERY" != "" ]; then
            IP6_EXTERNAL=$IP6_EXTERNAL_QUERY
            sed -i -e "/^IP6_EXTERNAL=/s|.*|IP6_EXTERNAL=\"$IP6_EXTERNAL\"|" $DGNT_SETTINGS_FILE
            printf "  %b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
        else
            IP6_EXTERNAL=""
            sed -i -e "/^IP6_EXTERNAL=/s|.*|IP6_EXTERNAL=\"\"|" $DGNT_SETTINGS_FILE
            printf "  %b%b %s Not Available!\\n" "${OVER}" "${CROSS}" "${str}"
        fi  
    fi  

    printf "\\n"


    # Check the current version of DigiByte Core, as well as the release type, if we don't already know them

      if [ "$DGB_STATUS" = "running" ] || [ "$DGB2_STATUS" = "running" ]; then
        printf "%b Checking DigiByte Core...\\n" "${INFO}"
      fi

    # If we don't already know, let's check if this is a pre-release version?
    if [ "$DGB_PRERELEASE" = "" ] && [ "$DGB_STATUS" != "not_detected" ]; then
        str="Is DigiByte Core the pre-release version?..."
        printf "%b %s" "${INFO}" "${str}"
        if [ -f "$DGB_INSTALL_LOCATION/.prerelease" ]; then
            DGB_PRERELEASE="YES"
            sed -i -e "/^DGB_PRERELEASE=/s|.*|DGB_PRERELEASE=\"$DGB_PRERELEASE\"|" $DGNT_SETTINGS_FILE
            printf "%b%b %s YES! [ .prerelease file located ] \\n" "${OVER}" "${TICK}" "${str}"
        else
            DGB_PRERELEASE="NO"
            sed -i -e "/^DGB_PRERELEASE=/s|.*|DGB_PRERELEASE=\"$DGB_PRERELEASE\"|" $DGNT_SETTINGS_FILE
            printf "%b%b %s NO!\\n" "${OVER}" "${CROSS}" "${str}"
        fi
    fi


    # If this is a pre-release version, get the current version from inside the .prerelease file 
    if [ "$DGB_PRERELEASE" = "YES" ] && [ "$DGB_STATUS" != "not_detected" ]; then
        str="Getting the version number from .prerelease file..."
        printf "%b %s" "${INFO}" "${str}"
        if [ -f "$DGB_INSTALL_LOCATION/.prerelease" ]; then
            source "$DGB_INSTALL_LOCATION/.prerelease"
            sed -i -e "/^DGB_VER_LOCAL=/s|.*|DGB_VER_LOCAL=\"$DGB_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
            printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
        else
            printf "%b%b %s NO!\\n" "${OVER}" "${CROSS}" "${str}"
        fi
    fi


      # Is primary DigiByte Node starting up?
      if [ "$DGB_STATUS" = "running" ]; then
        DGB_BLOCKCOUNT_LOCAL_QUERY=$(dgb_cli getblockcount 2>/dev/null)
        if [ "$DGB_BLOCKCOUNT_LOCAL_QUERY" = "" ]; then
          DGB_STATUS="startingup"
        else
          DGB_BLOCKCOUNT_LOCAL=$DGB_BLOCKCOUNT_LOCAL_QUERY
          DGB_BLOCKCOUNT_FORMATTED=$(printf "%'d" $DGB_BLOCKCOUNT_LOCAL)

          # Query current version number of DigiByte Core
          DGB_VER_LOCAL_QUERY=$(dgb_cli getnetworkinfo 2>/dev/null | grep subversion | cut -d ':' -f3 | cut -d '/' -f1)
          if [ "$DGB_VER_LOCAL_QUERY" != "" ] && [ "$DGB_PRERELEASE" = "NO" ]; then
            DGB_VER_LOCAL=$DGB_VER_LOCAL_QUERY
            sed -i -e "/^DGB_VER_LOCAL=/s|.*|DGB_VER_LOCAL=\"$DGB_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
          fi

        fi
      fi

      # Check if primary DigiByte Node is successfully responding to requests yet while starting up. If not, get the current error.
      if [ "$DGB_STATUS" = "startingup" ]; then
          
          # Query if digibyte has finished starting up. Display error. Send success to null.
          is_dgb_live_query=$($DGB_CLI $DGB_CLI_PROBE_TIMEOUT getblockcount 2>&1 1>/dev/null)
          if [ "$is_dgb_live_query" != "" ]; then
              DGB_ERROR_MSG=$(echo $is_dgb_live_query | cut -d ':' -f3)
              # (a node turning requests away because its request queue is full is busy, not starting up)
              [[ "${DGB_ERROR_MSG,,}" == *"work queue"* ]] && DGB_ERROR_MSG="Busy - waiting for it to respond..."
              clean_dgb_error_msg
          else
              DGB_STATUS="running"
          fi

      fi

      # Is secondary DigiByte Node starting up?
      if [ "$DGB2_STATUS" = "running" ]; then
        DGB2_BLOCKCOUNT_LOCAL_QUERY=$(dgb_cli -testnet getblockcount 2>/dev/null)
        if [ "$DGB2_BLOCKCOUNT_LOCAL_QUERY" = "" ]; then
          DGB2_STATUS="startingup"
        else
          DGB2_BLOCKCOUNT_LOCAL=$DGB2_BLOCKCOUNT_LOCAL_QUERY
          DGB2_BLOCKCOUNT_FORMATTED=$(printf "%'d" $DGB2_BLOCKCOUNT_LOCAL)

            # Query current version number of DigiByte Core, if the primary Node is not running
            if [ "$DGB_STATUS" != "running" ]; then
              DGB_VER_LOCAL_QUERY=$(dgb_cli -testnet getnetworkinfo 2>/dev/null | grep subversion | cut -d ':' -f3 | cut -d '/' -f1)
              if [ "$DGB_VER_LOCAL_QUERY" != "" ] && [ "$DGB_PRERELEASE" = "NO" ]; then
                DGB_VER_LOCAL=$DGB_VER_LOCAL_QUERY
                sed -i -e "/^DGB_VER_LOCAL=/s|.*|DGB_VER_LOCAL=\"$DGB_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
              fi
            fi

        fi
      fi

      # Check if secondary DigiByte Node is successfully responding to requests yet while starting up. If not, get the current error.
      if [ "$DGB2_STATUS" = "startingup" ]; then
          
          # Query if digibyte has finished starting up. Display error. Send success to null.
          is_dgb2_live_query=$($DGB_CLI $DGB_CLI_PROBE_TIMEOUT -testnet getblockcount 2>&1 1>/dev/null)
          if [ "$is_dgb2_live_query" != "" ]; then
              DGB2_ERROR_MSG=$(echo $is_dgb2_live_query | cut -d ':' -f3)
              # (a node turning requests away because its request queue is full is busy, not starting up)
              [[ "${DGB2_ERROR_MSG,,}" == *"work queue"* ]] && DGB2_ERROR_MSG="Busy - waiting for it to respond..."
              clean_dgb_error_msg
          else
              DGB2_STATUS="running"
          fi

      fi


      # Compare sored software versions to check if there are any updates

      printf "%b Checking Software Versions...\\n" "${INFO}"

      # Are we running a pre-release or a release version of DigiByte Core?
      # Refer to the stored variables in diginode.settings
        if [ "$DGB_PRERELEASE" = "NO" ]; then
            DGB_VER_GITHUB=$DGB_VER_RELEASE
        elif [ "$DGB_PRERELEASE" = "YES" ] && [ "$DGB_VER_PRERELEASE" = "" ]; then
            DGB_VER_GITHUB=$DGB_VER_RELEASE
        elif [ "$DGB_PRERELEASE" = "YES" ]; then
            DGB_VER_GITHUB=$DGB_VER_PRERELEASE
        fi

      # If there is actually a local version of DigiByte Core, and a stored remote version, check for an update
      if [ "$DGB_VER_LOCAL" != "" ] && [ "$DGB_VER_GITHUB" != "" ]; then

           dgb_update_status=$(is_dgb_newer_version "$DGB_VER_LOCAL" "$DGB_VER_GITHUB")

          if [ "$dgb_update_status" = "update_available" ]; then
            DGB_UPDATE_AVAILABLE="yes"
          else
            DGB_UPDATE_AVAILABLE="no"
          fi
      fi

      # Check remotely for release versions if there is not already one stored
      # This can happen when the script if running for the first time, or the diginode.settings file has been deleted
      # Also check if an update is available, to be sure it has been verified for this DigiNode before telling the user about it

      if [ "$DGB_VER_GITHUB" = "" ] || [ "$DGB_UPDATE_AVAILABLE" = "yes" ]; then

            check_digibyte_update

    fi

    # Get the current network chain
    if [ "$DGB_STATUS" = "startingup" ] && [ "$DGB_STATUS" = "running" ]; then
        # scrape digibyte.conf
        scrape_digibyte_conf

        # query for digibyte network
        query_digibyte_chain
    fi


      ##### CHECK FOR UPDATES BY COMPARING VERSION NUMBERS #######

      # Check if there is an update for DigiNode Tools
      if [ $(version $DGNT_VER_LOCAL) -ge $(version $DGNT_VER_RELEASE) ]; then
        DGNT_UPDATE_AVAILABLE="no"
      else
        DGNT_UPDATE_AVAILABLE="yes"
      fi

      # If there is actually a local version of NodeJS, check for an update
      if [ "$NODEJS_VER_LOCAL" != "" ]; then
          # Check if there is an update for NodeJS
          if [ $(version $NODEJS_VER_LOCAL) -ge $(version $NODEJS_VER_RELEASE) ]; then
            NODEJS_UPDATE_AVAILABLE="no"
          else
            NODEJS_UPDATE_AVAILABLE="yes"
          fi
      fi

      # If there is actually a local version of Kubo, check for an update
      if [ "$IPFS_VER_LOCAL" != "" ]; then
          # Check if there is an update for NodeJS
          if [ $(version $IPFS_VER_LOCAL) -ge $(version $IPFS_VER_RELEASE) ]; then
            IPFS_UPDATE_AVAILABLE="no"
          else
            IPFS_UPDATE_AVAILABLE="yes"
          fi
      fi

      if [ "$DGA_VER_MJR_LOCAL" != "" ]; then

          # Check if there is an update for DigiAsset Node
          if [ $(version $DGA_VER_MJR_LOCAL) -ge $(version $DGA_VER_MJR_RELEASE) ]; then
            DGA_UPDATE_AVAILABLE="no"
          else
            DGA_UPDATE_AVAILABLE="yes"
          fi
      fi

      # If SM_DISPLAY_VALUE is to to neither YES or NO, update diginode.settings
    if [ "$SM_DISPLAY_BALANCE" != "YES" ] && [ "$SM_DISPLAY_BALANCE" != "NO" ]; then
          # Log date of this Dashboard run to diginode.settings
          str="No value detected for displaying DigiByte wallet balance. Setting to YES..."
          printf "%b %s" "${INFO}" "${str}"
          SM_DISPLAY_BALANCE=YES
          sed -i -e "/^SM_DISPLAY_BALANCE=/s|.*|SM_DISPLAY_BALANCE=YES|" $DGNT_SETTINGS_FILE
          printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    fi

    if [ "$SM_DISPLAY_BALANCE" = "YES" ] && [ "$DGB_WALLET_STATUS" = "enabled" ]; then
        # Lookup current wallet balance
        get_dgb_wallet_balance
    fi

    if [ "$DGA_STATUS" = "running" ]; then
        printf "%b Checking DigiAsset Node...\\n" "${INFO}"
    fi

    # Query the DigiAsset Node console
    update_dga_console

    # Choose a random DigiFact
    digifact_randomize

    printf "\\n"

    # Enable the DigiByte Core mainnet port test (primary node) if it seems it has never run before
    if [ "$DGB_MAINNET_PORT_TEST_ENABLED" != "YES" ] && [ "$DGB_MAINNET_PORT_TEST_ENABLED" != "NO" ] && [ "$DGB_NETWORK_CURRENT" = "MAINNET" ]; then

        
        printf "%b Enabling DigiByte Core MAINNET Port Test...\n" "${INFO}"

        DGB_MAINNET_PORT_TEST_ENABLED="YES"
        sed -i -e "/^DGB_MAINNET_PORT_TEST_ENABLED=/s|.*|DGB_MAINNET_PORT_TEST_ENABLED=\"$DGB_MAINNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
    fi

    # Enable the DigiByte Core testnet port test (primary node) if it seems it has never run before
    if [ "$DGB_TESTNET_PORT_TEST_ENABLED" != "YES" ] && [ "$DGB_TESTNET_PORT_TEST_ENABLED" != "NO" ] && [ "$DGB_NETWORK_CURRENT" = "TESTNET" ]; then

        
        printf "%b Enabling DigiByte Core TESTNET Port Test...\n" "${INFO}"

        DGB_TESTNET_PORT_TEST_ENABLED="YES"
        sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
    fi

    # Enable the DigiByte Core testnet port test (secondary node) if it seems it has never run before
    if [ "$DGB_TESTNET_PORT_TEST_ENABLED" != "YES" ] && [ "$DGB_TESTNET_PORT_TEST_ENABLED" != "NO" ] && [ "$DGB_DUAL_NODE" = "YES" ]; then

        
        printf "%b Enabling DigiByte Core TESTNET Port Test...\n" "${INFO}"

        DGB_TESTNET_PORT_TEST_ENABLED="YES"
        sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
    fi

    # Enable the IPFS port test if it seems it has never run before
    if [ "$IPFS_PORT_TEST_ENABLED" != "YES" ] && [ "$IPFS_PORT_TEST_ENABLED" != "NO" ]; then

        printf "%b Enabling IPFS Port Test...\n" "${INFO}"

        IPFS_PORT_TEST_ENABLED="YES"
        sed -i -e "/^IPFS_PORT_TEST_ENABLED=/s|.*|IPFS_PORT_TEST_ENABLED=\"$IPFS_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
    fi



    # Set time since last pass that port tests are reenabled
    PORT_TEST_RESET_DELAY=86400

    # make sure the port test pass dates are stored as unix time - banana

    # check if digibyte mainnet pass test date is stored as an integer (in prior versions of diginode dashboard, it wasn't)
    if [[ ! "$DGB_MAINNET_PORT_TEST_PASS_DATE" =~ ^-?[0-9]+$ ]]; then
        printf "%b Changing DigiByte Core MAINNET Port Test date to unix time...\n" "${INFO}"
        DGB_MAINNET_PORT_TEST_PASS_DATE=$(( TIME_NOW_UNIX - PORT_TEST_RESET_DELAY ))
        sed -i -e "/^DGB_MAINNET_PORT_TEST_PASS_DATE=/s|.*|DGB_MAINNET_PORT_TEST_PASS_DATE=\"$DGB_MAINNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
    fi
    # check if digibyte mainnet pass test date is stored as an integer (in prior versions of diginode dashboard, it wasn't)
    if [[ ! "$DGB_TESTNET_PORT_TEST_PASS_DATE" =~ ^-?[0-9]+$ ]]; then
        printf "%b Changing DigiByte Core TESTNET Port Test date to unix time...\n" "${INFO}"
        DGB_TESTNET_PORT_TEST_PASS_DATE=$(( TIME_NOW_UNIX - PORT_TEST_RESET_DELAY ))
        sed -i -e "/^DGB_TESTNET_PORT_TEST_PASS_DATE=/s|.*|DGB_TESTNET_PORT_TEST_PASS_DATE=\"$DGB_TESTNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
    fi
    # check if ipfs pass test date is stored as an integer (in prior versions of diginode dashboard, it wasn't)
    if [[ ! "$IPFS_PORT_TEST_PASS_DATE" =~ ^-?[0-9]+$ ]]; then
        printf "%b Changing IPFS Port Test date to unix time...\n" "${INFO}"
        IPFS_PORT_TEST_PASS_DATE=$(( TIME_NOW_UNIX - PORT_TEST_RESET_DELAY ))
        sed -i -e "/^IPFS_PORT_TEST_PASS_DATE=/s|.*|IPFS_PORT_TEST_PASS_DATE=\"$IPFS_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
    fi

    # calculate time since last port tests
    DGB_MAINNET_PORT_TEST_TIME_SINCE_PASS=$(( TIME_NOW_UNIX - DGB_MAINNET_PORT_TEST_PASS_DATE ))
    DGB_TESTNET_PORT_TEST_TIME_SINCE_PASS=$(( TIME_NOW_UNIX - DGB_TESTNET_PORT_TEST_PASS_DATE ))
    IPFS_PORT_TEST_TIME_SINCE_PASS=$(( TIME_NOW_UNIX - IPFS_PORT_TEST_PASS_DATE ))


    # Enable the DigiByte Core mainnet port test if it last passed more than 24 hours ago
    if [ "$DGB_MAINNET_PORT_TEST_ENABLED" = "NO" ] && [ "$DGB_MAINNET_PORT_TEST_TIME_SINCE_PASS" -ge "$PORT_TEST_RESET_DELAY" ]; then

        printf "%b Re-enabling DigiByte Core MAINNET Port Test...\n" "${INFO}"

        DGB_MAINNET_PORT_TEST_ENABLED="YES"
        sed -i -e "/^DGB_MAINNET_PORT_TEST_ENABLED=/s|.*|DGB_MAINNET_PORT_TEST_ENABLED=\"$DGB_MAINNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
    fi

    # Enable the DigiByte Core testnet port test if it last passed more than 24 hours ago
    if [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "NO" ] && [ "$DGB_TESTNET_PORT_TEST_TIME_SINCE_PASS" -ge "$PORT_TEST_RESET_DELAY" ]; then

        printf "%b Re-enabling DigiByte Core TESTNET Port Test...\n" "${INFO}"

        DGB_TESTNET_PORT_TEST_ENABLED="YES"
        sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
    fi

    # Enable the IPFS port test if it seems if it last passed more than 24 hours ago
    if [ "$IPFS_PORT_TEST_ENABLED" != "YES" ] && [ "$IPFS_PORT_TEST_ENABLED" != "NO" ]; then

        printf "%b Re-enabling IPFS Port Test...\n" "${INFO}"

        IPFS_PORT_TEST_ENABLED="YES"
        sed -i -e "/^IPFS_PORT_TEST_ENABLED=/s|.*|IPFS_PORT_TEST_ENABLED=\"$IPFS_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
    fi




    # If the DigiByte Core MAINNET port test (primary node) is disabled, check if the external IP address has changed
    if [ "$DGB_MAINNET_PORT_TEST_ENABLED" = "NO" ] && [ "$DGB_NETWORK_CURRENT" = "MAINNET" ]; then

        # If the External IP address has changed since the last port test was run, reset and re-enable the port test
        if [ "$DGB_MAINNET_PORT_TEST_EXTERNAL_IP" != "$IP4_EXTERNAL" ]; then

            printf "%b External IP address has changed. Re-enabling DigiByte Core MAINNET Port Test...\n" "${INFO}"

            DGB_MAINNET_PORT_TEST_ENABLED="YES"
            sed -i -e "/^DGB_MAINNET_PORT_TEST_ENABLED=/s|.*|DGB_MAINNET_PORT_TEST_ENABLED=\"$DGB_MAINNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_FWD_STATUS=""
            sed -i -e "/^DGB_MAINNET_PORT_FWD_STATUS=/s|.*|DGB_MAINNET_PORT_FWD_STATUS=\"$DGB_MAINNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_TEST_PASS_DATE=""
            sed -i -e "/^DGB_MAINNET_PORT_TEST_PASS_DATE=/s|.*|DGB_MAINNET_PORT_TEST_PASS_DATE=\"$DGB_MAINNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_TEST_EXTERNAL_IP=""
            sed -i -e "/^DGB_MAINNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_MAINNET_PORT_TEST_EXTERNAL_IP=\"$DGB_MAINNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_NUMBER_SAVED=""
            sed -i -e "/^DGB_MAINNET_PORT_NUMBER_SAVED=/s|.*|DGB_MAINNET_PORT_NUMBER_SAVED=\"$DGB_MAINNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

        # If the current DigiByte port has changed since the last port test was run, reset and re-enable the port test
        elif [ "$DGB_LISTEN_PORT" != "$DGB_MAINNET_PORT_NUMBER_SAVED" ]; then

            printf "%b DigiByte Core MAINNET listening port number has changed. Enabling Port Test...\n" "${INFO}"

            DGB_MAINNET_PORT_TEST_ENABLED="YES"
            sed -i -e "/^DGB_MAINNET_PORT_TEST_ENABLED=/s|.*|DGB_MAINNET_PORT_TEST_ENABLED=\"$DGB_MAINNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_FWD_STATUS=""
            sed -i -e "/^DGB_MAINNET_PORT_FWD_STATUS=/s|.*|DGB_MAINNET_PORT_FWD_STATUS=\"$DGB_MAINNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_TEST_PASS_DATE=""
            sed -i -e "/^DGB_MAINNET_PORT_TEST_PASS_DATE=/s|.*|DGB_MAINNET_PORT_TEST_PASS_DATE=\"$DGB_MAINNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_TEST_EXTERNAL_IP=""
            sed -i -e "/^DGB_MAINNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_MAINNET_PORT_TEST_EXTERNAL_IP=\"$DGB_MAINNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_NUMBER_SAVED=""
            sed -i -e "/^DGB_MAINNET_PORT_NUMBER_SAVED=/s|.*|DGB_MAINNET_PORT_NUMBER_SAVED=\"$DGB_MAINNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

        fi

    fi

    # If the DigiByte Core TESTNET port test (primary node) is disabled, check if the external IP address has changed
    if [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "NO" ] && [ "$DGB_NETWORK_CURRENT" = "TESTNET" ]; then

        # If the External IP address has changed since the last port test was run, reset and re-enable the port test
        if [ "$DGB_TESTNET_PORT_TEST_EXTERNAL_IP" != "$IP4_EXTERNAL" ]; then

            printf "%b External IP address has changed. Re-enabling DigiByte Core TESTNET Port Test...\n" "${INFO}"

            DGB_TESTNET_PORT_TEST_ENABLED="YES"
            sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_FWD_STATUS=""
            sed -i -e "/^DGB_TESTNET_PORT_FWD_STATUS=/s|.*|DGB_TESTNET_PORT_FWD_STATUS=\"$DGB_TESTNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_PASS_DATE=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_PASS_DATE=/s|.*|DGB_TESTNET_PORT_TEST_PASS_DATE=\"$DGB_TESTNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_EXTERNAL_IP=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_TESTNET_PORT_TEST_EXTERNAL_IP=\"$DGB_TESTNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_NUMBER_SAVED=""
            sed -i -e "/^DGB_TESTNET_PORT_NUMBER_SAVED=/s|.*|DGB_TESTNET_PORT_NUMBER_SAVED=\"$DGB_TESTNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

        # If the current DigiByte port has changed since the last port test was run, reset and re-enable the port test
        elif [ "$DGB_LISTEN_PORT" != "$DGB_TESTNET_PORT_NUMBER_SAVED" ]; then

            printf "%b DigiByte Core TESTNET listening port number has changed. Enabling Port Test...\n" "${INFO}"

            DGB_TESTNET_PORT_TEST_ENABLED="YES"
            sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_FWD_STATUS=""
            sed -i -e "/^DGB_TESTNET_PORT_FWD_STATUS=/s|.*|DGB_TESTNET_PORT_FWD_STATUS=\"$DGB_TESTNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_PASS_DATE=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_PASS_DATE=/s|.*|DGB_TESTNET_PORT_TEST_PASS_DATE=\"$DGB_TESTNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_EXTERNAL_IP=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_TESTNET_PORT_TEST_EXTERNAL_IP=\"$DGB_TESTNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_NUMBER_SAVED=""
            sed -i -e "/^DGB_TESTNET_PORT_NUMBER_SAVED=/s|.*|DGB_TESTNET_PORT_NUMBER_SAVED=\"$DGB_TESTNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

        fi

    fi

    # If the DigiByte Core TESTNET port test (secondary node) is disabled, check if the external IP address has changed
    if [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "NO" ] && [ "$DGB_DUAL_NODE" = "YES" ]; then

        # If the External IP address has changed since the last port test was run, reset and re-enable the port test
        if [ "$DGB_TESTNET_PORT_TEST_EXTERNAL_IP" != "$IP4_EXTERNAL" ]; then

            printf "%b External IP address has changed. Re-enabling DigiByte Core TESTNET Port Test...\n" "${INFO}"

            DGB_TESTNET_PORT_TEST_ENABLED="YES"
            sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_FWD_STATUS=""
            sed -i -e "/^DGB_TESTNET_PORT_FWD_STATUS=/s|.*|DGB_TESTNET_PORT_FWD_STATUS=\"$DGB_TESTNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_PASS_DATE=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_PASS_DATE=/s|.*|DGB_TESTNET_PORT_TEST_PASS_DATE=\"$DGB_TESTNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_EXTERNAL_IP=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_TESTNET_PORT_TEST_EXTERNAL_IP=\"$DGB_TESTNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_NUMBER_SAVED=""
            sed -i -e "/^DGB_TESTNET_PORT_NUMBER_SAVED=/s|.*|DGB_TESTNET_PORT_NUMBER_SAVED=\"$DGB_TESTNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

        # If the current DigiByte port has changed since the last port test was run, reset and re-enable the port test
        elif [ "$DGB_LISTEN_PORT" != "$DGB_TESTNET_PORT_NUMBER_SAVED" ]; then

            printf "%b DigiByte Core TESTNET listening port number has changed. Enabling Port Test...\n" "${INFO}"

            DGB_TESTNET_PORT_TEST_ENABLED="YES"
            sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_FWD_STATUS=""
            sed -i -e "/^DGB_TESTNET_PORT_FWD_STATUS=/s|.*|DGB_TESTNET_PORT_FWD_STATUS=\"$DGB_TESTNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_PASS_DATE=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_PASS_DATE=/s|.*|DGB_TESTNET_PORT_TEST_PASS_DATE=\"$DGB_TESTNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_EXTERNAL_IP=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_TESTNET_PORT_TEST_EXTERNAL_IP=\"$DGB_TESTNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_NUMBER_SAVED=""
            sed -i -e "/^DGB_TESTNET_PORT_NUMBER_SAVED=/s|.*|DGB_TESTNET_PORT_NUMBER_SAVED=\"$DGB_TESTNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

        fi

    fi

    # If the IPFS port test is disabled, check if the external IP address has changed
    if [ "$IPFS_PORT_TEST_ENABLED" = "NO" ]; then

        # If the External IP address has changed since the last port test was run, reset and re-enable the port test
        if [ "$IPFS_PORT_TEST_EXTERNAL_IP" != "$IP4_EXTERNAL" ]; then

            printf "%b External IP address has changed. Enabling IPFS Port Test...\n" "${INFO}"

            IPFS_PORT_TEST_ENABLED="YES"
            sed -i -e "/^IPFS_PORT_TEST_ENABLED=/s|.*|IPFS_PORT_TEST_ENABLED=\"$IPFS_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_FWD_STATUS=""
            sed -i -e "/^IPFS_PORT_FWD_STATUS=/s|.*|IPFS_PORT_FWD_STATUS=\"$IPFS_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_TEST_PASS_DATE=""
            sed -i -e "/^IPFS_PORT_TEST_PASS_DATE=/s|.*|IPFS_PORT_TEST_PASS_DATE=\"$IPFS_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_TEST_EXTERNAL_IP=""
            sed -i -e "/^IPFS_PORT_TEST_EXTERNAL_IP=/s|.*|IPFS_PORT_TEST_EXTERNAL_IP=\"$IPFS_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_NUMBER_SAVED=""
            sed -i -e "/^IPFS_PORT_NUMBER_SAVED=/s|.*|IPFS_PORT_NUMBER_SAVED=\"$IPFS_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

        # If the current IPFS port has changed since the last port test was run, reset and re-enable the port test
        elif [ "$IPFS_PORT_NUMBER" != "$IPFS_PORT_NUMBER_SAVED" ]; then

            printf "%b IPFS port number has changed. Enabling IPFS Port Test...\n" "${INFO}"

            IPFS_PORT_TEST_ENABLED="YES"
            sed -i -e "/^IPFS_PORT_TEST_ENABLED=/s|.*|IPFS_PORT_TEST_ENABLED=\"$IPFS_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_FWD_STATUS=""
            sed -i -e "/^IPFS_PORT_FWD_STATUS=/s|.*|IPFS_PORT_FWD_STATUS=\"$IPFS_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_TEST_PASS_DATE=""
            sed -i -e "/^IPFS_PORT_TEST_PASS_DATE=/s|.*|IPFS_PORT_TEST_PASS_DATE=\"$IPFS_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_TEST_EXTERNAL_IP=""
            sed -i -e "/^IPFS_PORT_TEST_EXTERNAL_IP=/s|.*|IPFS_PORT_TEST_EXTERNAL_IP=\"$IPFS_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_NUMBER_SAVED=""
            sed -i -e "/^IPFS_PORT_NUMBER_SAVED=/s|.*|IPFS_PORT_NUMBER_SAVED=\"$IPFS_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

        fi

    fi

    str="Is Argon One Fan software installed?..."
    printf "%b %s" "${INFO}" "${str}"

    which argonone-cli 2>/dev/null
    if [ $? -eq 0 ]; then
        printf "%b%b %s Yes!\\n" "${OVER}" "${TICK}" "${str}"
        ARGON_FAN="yes"
    else
        printf "%b%b %s No!\\n" "${OVER}" "${INFO}" "${str}"
        ARGON_FAN="no"
    fi

#    if [ "$ARGON_FAN" = "yes" ]; then
#        str="Getting Argon One fan setttings..."
#        printf "%b %s" "${INFO}" "${str}"
# 
         # Query fan speeds and temps from argonone-cli
 #       argon_fan_speeds=$(argonone-cli --decode | grep "Fan Speeds set to" | awk -F 'set to ' '{print $2}')
 #       argon_fan_temps=$(argonone-cli --decode | grep "Fan Temps set to" | awk -F 'set to ' '{print $2}')

        # Convert fan speeds and temps to arrays
 #       IFS=' ' read -ra argon_speeds <<< "$argon_fan_speeds"
 #       IFS=' ' read -ra argon_temps <<< "$argon_fan_speeds"

 #       printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"

 #   fi

    #banana

    str="Starting background process for CPU stats..."
    printf "%b %s" "${INFO}" "${str}"

    # Get number of CPU cores
    cpu_cores=$(nproc)

    # Paths for temporary files to store CPU usage values
    cpu1_file=$(mktemp)
    avg_file=$(mktemp)

    # Start the get_cpu_stats function in the background
    get_cpu_stats &

    bg_cpu_stats_pid=$!

    printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"


    # Enable displaying startup messaging for first loop
    STARTUP_LOOP=true

    # Declare the associative array to store the table variables
    declare -A global_variables_table

    # Get the current terminal width
    term_width=$(tput cols)

}

TEST_CONDITION=0

######################################################################################
############## THE LOOP STARTS HERE - ENTIRE LOOP RUNS ONCE A SECOND #################
######################################################################################

# Lookup the version and branch of the installed DigiNode Tools, and update the version shown in the Dashboard.
# Runs at startup as well as every 15 minutes, so the Dashboard never shows the version stored in diginode.settings
# (which can be out of date, e.g. straight after an upgrade).
get_dgnt_local_version() {

    # Lookup DigiNode Tools local version and branch, if any
    if [[ -f "$DGNT_MONITOR_SCRIPT" ]]; then
        dgnt_ver_local_query=$(cat $DGNT_MONITOR_SCRIPT | grep -m1 DGNT_VER_LOCAL  | cut -d'=' -f2)
        dgnt_branch_local_query=$(git -C $DGNT_LOCATION rev-parse --abbrev-ref HEAD 2>/dev/null)
    fi

    # If we get a valid version number, update the stored local version
    if [ "$dgnt_ver_local_query" != "" ]; then
        DGNT_VER_LOCAL=$dgnt_ver_local_query
        sed -i -e "/^DGNT_VER_LOCAL=/s|.*|DGNT_VER_LOCAL=\"$DGNT_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
    fi

    # If we get a valid local branch, update the stored local branch
    if [ "$dgnt_branch_local_query" != "" ]; then
        # If it returns head, set it to release
        if [ "$dgnt_branch_local_query" = "HEAD" ]; then
            dgnt_branch_local_query="release"
        fi
        DGNT_BRANCH_LOCAL=$dgnt_branch_local_query
        sed -i -e "/^DGNT_BRANCH_LOCAL=/s|.*|DGNT_BRANCH_LOCAL=\"$DGNT_BRANCH_LOCAL\"|" $DGNT_SETTINGS_FILE
    fi

    # Update DigiNode Tools display variable
    if [ "$DGNT_BRANCH_LOCAL" = "release" ]; then
        DGNT_VER_LOCAL_DISPLAY="v${DGNT_VER_LOCAL}"
        sed -i -e "/^DGNT_VER_LOCAL_DISPLAY=/s|.*|DGNT_VER_LOCAL_DISPLAY=\"$DGNT_VER_LOCAL_DISPLAY\"|" $DGNT_SETTINGS_FILE
    elif [ "$DGNT_BRANCH_LOCAL" = "develop" ]; then
        DGNT_VER_LOCAL_DISPLAY="dev-branch"
        sed -i -e "/^DGNT_VER_LOCAL_DISPLAY=/s|.*|DGNT_VER_LOCAL_DISPLAY=\"$DGNT_VER_LOCAL_DISPLAY\"|" $DGNT_SETTINGS_FILE
    elif [ "$DGNT_BRANCH_LOCAL" = "main" ]; then
        DGNT_VER_LOCAL_DISPLAY="main-branch"
        sed -i -e "/^DGNT_VER_LOCAL_DISPLAY=/s|.*|DGNT_VER_LOCAL_DISPLAY=\"$DGNT_VER_LOCAL_DISPLAY\"|" $DGNT_SETTINGS_FILE
    elif [ "$DGNT_BRANCH_LOCAL" = "preview" ]; then
        DGNT_VER_LOCAL_DISPLAY="v${DGNT_VER_LOCAL} Preview"
        sed -i -e "/^DGNT_VER_LOCAL_DISPLAY=/s|.*|DGNT_VER_LOCAL_DISPLAY=\"$DGNT_VER_LOCAL_DISPLAY\"|" $DGNT_SETTINGS_FILE
    elif is_dgnt_feature_branch "$DGNT_BRANCH_LOCAL"; then
        # Feature branch (installed with --dgntbranch=) - show the branch name
        DGNT_VER_LOCAL_DISPLAY="$DGNT_BRANCH_LOCAL"
        sed -i -e "/^DGNT_VER_LOCAL_DISPLAY=/s|.*|DGNT_VER_LOCAL_DISPLAY=\"$DGNT_VER_LOCAL_DISPLAY\"|" $DGNT_SETTINGS_FILE
    fi
}

status_loop() {

# If the SSH connection drops (hang-up) or the Dashboard is told to stop, exit properly - quit_message (the EXIT trap)
# then stops the CPU usage job and tidies up - rather than carrying on with no terminal.
trap 'exit 129' HUP
trap 'exit 143' TERM

while :
do

# The terminal has gone (e.g. the SSH connection dropped without a hang-up reaching us): stop, rather than keep running
# in the background with nobody watching. (Opening /dev/tty fails once the terminal has gone; no program is started.)
if ! { true > /dev/tty; } 2>/dev/null; then
    exit 129
fi


# Optional loop counter - useful for debugging
# echo "Loop Count: $loopcounter"

# Quit Dashboard automatically based on the time set in diginode.settings
# Dashboard will run indefinitely if the value is set to 0

# First convert SM_AUTO_QUIT from minutes into seconds

if [ $SM_AUTO_QUIT -gt 0 ]; then
  auto_quit_seconds=$(( $SM_AUTO_QUIT*60 ))
  auto_quit_current_elapsed=$(( $TIME_NOW_UNIX - $auto_quit_counter ))

  if [ $auto_quit_current_elapsed -gt $auto_quit_seconds ]; then
      auto_quit=true
      exit
  fi
fi

if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Updating Status: 1 Second Loop...\\n" "${INFO}"
fi




# ------------------------------------------------------------------------------
#    UPDATE EVERY 1 SECOND - HARDWARE
# ------------------------------------------------------------------------------

# Update timenow variable with current time. Each frame is shown at the start of the second its clock shows (see the
# wait at the end of the loop): normally the second after the last frame shown, so no second is ever skipped. Straight
# after a key press, the frame is shown at once with the current second. If the Dashboard has fallen behind (e.g. a
# refresh took over a second), it catches up with the current second. (bash 5 and later work this out themselves;
# older bash uses date and shows each frame straight away.)
dash_shown_at=""
if [ -n "$EPOCHSECONDS" ]; then
    TIME_NOW_UNIX=$EPOCHSECONDS
    if [ "$dash_show_now" = "YES" ] || [ -z "$dash_last_shown" ]; then
        dash_shown_at=$TIME_NOW_UNIX
        [ -n "$dash_last_shown" ] && [ "$dash_last_shown" -gt "$dash_shown_at" ] && dash_shown_at=$dash_last_shown
    else
        dash_shown_at=$(( dash_last_shown + 1 ))
        [ "$dash_shown_at" -lt "$TIME_NOW_UNIX" ] && dash_shown_at=$TIME_NOW_UNIX
        [ "$dash_shown_at" -gt $(( TIME_NOW_UNIX + 1 )) ] && dash_shown_at=$(( TIME_NOW_UNIX + 1 ))
    fi
    TZ=UTC printf -v TIME_NOW '%(%A, %d %B %Y %H:%M:%S %Z)T' "$dash_shown_at"
else
    TIME_NOW=$(date -u +"%A, %d %B %Y %H:%M:%S %Z")
    TIME_NOW_UNIX=$(date +%s)
fi
loopcounter=$((loopcounter+1))

# Get current memory usage
# (one call to free; "free" memory is the available column - memory used for caching is given back when needed)
while read -r free_label free_total free_used free_free free_shared free_cache free_avail; do
    case "$free_label" in
        Mem:)  RAMUSED_HR=$free_used;  RAMAVAIL_HR=$free_avail ;;
        Swap:) SWAPUSED_HR=$free_used; SWAPAVAIL_HR=$free_free ;;
    esac
done < <(free --mega -h)

# Memory and swap used, in % (for the usage bars) - read from /proc/meminfo by bash itself, no program started.
# Used memory = total - available, as free works it out.
RAM_USED_PERC=""; SWAP_USED_PERC=""
mi_mt=0; mi_ma=0; mi_st=0; mi_sf=0
if [ -r /proc/meminfo ]; then
    while read -r mi_key mi_val _; do
        case "$mi_key" in
            MemTotal:) mi_mt=$mi_val ;;
            MemAvailable:) mi_ma=$mi_val ;;
            SwapTotal:) mi_st=$mi_val ;;
            SwapFree:) mi_sf=$mi_val ;;
        esac
    done < /proc/meminfo
    [ "$mi_mt" -gt 0 ] && RAM_USED_PERC=$(( (mi_mt - mi_ma) * 100 / mi_mt ))
    [ "$mi_st" -gt 0 ] && SWAP_USED_PERC=$(( (mi_st - mi_sf) * 100 / mi_st ))
fi

# Get current system temp
temperature=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)

# Only calculate temp if a value was returned
if [ "$temperature" != "" ]; then

  # Convert temperature to Degrees C
  TEMP_C=$((temperature/1000))

  # Convert temperature to Degrees F
  TEMP_F=$(echo "scale=1; (($temperature / 1000) * 9 / 5) + 32" | bc | awk '{printf("%d\n", $1 + 0.5)}')

fi

# Raspberry Pi warnings (short of power, too hot, USB power limited) - checked every 10 seconds
if [ -x /usr/local/sbin/diginode-pi ] && [ $(( SECONDS - ${pi_flags_checked:--100} )) -ge 10 ]; then
    pi_flags_checked=$SECONDS
    pi_flags=$(/usr/local/sbin/diginode-pi --flags 2>/dev/null)
    case "$pi_flags" in *power=now*) PI_POWER=now ;; *power=earlier*) PI_POWER=earlier ;; *) PI_POWER=ok ;; esac
    case "$pi_flags" in *heat=now*) PI_HEAT=now ;; *heat=earlier*) PI_HEAT=earlier ;; *) PI_HEAT=ok ;; esac
    case "$pi_flags" in *usb=limited*) PI_USB=limited ;; *) PI_USB=ok ;; esac
fi

# ------------------------------------------------------------------------------
#    UPDATE EVERY 1 SECOND - CPU USAGE 
# ------------------------------------------------------------------------------


# This all runs as a background process now. See get_cpu_stats function



# ------------------------------------------------------------------------------
#    UPDATE EVERY 1 SECOND - PRIMARY DIGIBYTE NODE 
# ------------------------------------------------------------------------------

# Check if primary DigiByte Node is actually installed
if [ $DGB_STATUS != "not_detected" ]; then

    # Is digibyted running as a service?
    systemctl is-active --quiet digibyted && DGB_STATUS="running" || DGB_STATUS="checkagain"

    # If it is not running as a service, check if digibyted is running via the command line
    if [ "$DGB_STATUS" = "checkagain" ] && [ "$DGB_DUAL_NODE" = "NO" ]; then
      if [ "" != "$(pgrep digibyted)" ]; then
        DGB_STATUS="running"
      fi
    fi

    # If digibyted is not running via the command line, check if digibyte-qt is running
    if [ "$DGB_STATUS" = "checkagain" ] && [ "$DGB_DUAL_NODE" = "NO" ]; then
        if [ "" != "$(pgrep digibyte-qt)" ]; then
            DGB_STATUS="running"
        fi
    fi

    if [ "$DGB_STATUS" = "checkagain" ]; then
            DGB_STATUS="stopped"
            DGB_BLOCKSYNC_PROGRESS=""
            DGB_ERROR_MSG=""
            RPC_PORT=""
    fi

    # Move the spinner on, shown while the node is starting up or busy
    DGB_SPINNER_I=$(( (${DGB_SPINNER_I:-0} + 1) % 4 ))

    # Quick check that the node is answering. If it is running but too busy to answer in time (e.g. while syncing),
    # show that it is busy and don't ask it anything else this time round, so the Dashboard doesn't appear frozen.
    #
    # Grace period: while a node syncs it is often too busy to answer for a second or so (a time-out, or its request queue
    # is full and it turns requests away - "work queue depth exceeded"). If it was answering before, keep
    # showing its last figures (ask it nothing else this time) until it hasn't answered for 10 seconds in a row - only then
    # show it as busy. Otherwise the screen flickers between the node's figures and "not responding".
    dgb_busy_now="NO"
    dgb_hold="NO"
    if [ "$DGB_STATUS" = "running" ]; then
        dgb_probe=$($DGB_CLI $DGB_CLI_PROBE_TIMEOUT getblockcount 2>&1)
        if [[ "$dgb_probe" =~ ^[0-9]+$ ]]; then
            dgb_unanswered_since=""
        else
            [ -z "$dgb_unanswered_since" ] && dgb_unanswered_since=$SECONDS
            if [ -n "$DGB_BLOCKCOUNT_LOCAL" ] && [ "$dgb_was_answering" = "YES" ] && [ $(( SECONDS - dgb_unanswered_since )) -lt 10 ]; then
                dgb_hold="YES"
            elif [[ "$dgb_probe" == *"timeout"* ]] || [[ "${dgb_probe,,}" == *"work queue"* ]]; then
                dgb_busy_now="YES"
                DGB_STATUS="startingup"
                DGB_ERROR_MSG="Busy - waiting for it to respond..."
            fi
        fi
    fi

    # If we think the blockchain is running, check the blockcount (not while holding its last figures, see above)
    if [ "$DGB_STATUS" = "running" ] && [ "$dgb_hold" != "YES" ]; then

        # If the blockchain is not yet synced, get blockcount
        if [ "$DGB_BLOCKSYNC_PROGRESS" = "" ] || [ "$DGB_BLOCKSYNC_PROGRESS" = "notsynced" ]; then
          dgb_query_start=$SECONDS
          DGB_BLOCKCOUNT_LOCAL=$(dgb_cli getblockcount 2>/dev/null)
          DGB_BLOCKCOUNT_FORMATTED=$(printf "%'d" $DGB_BLOCKCOUNT_LOCAL)

          # If we don't get a response, assume it is starting up
          if [ "$DGB_BLOCKCOUNT_LOCAL" = "" ] && [ $((SECONDS - dgb_query_start)) -ge $DGB_RPC_TIMEOUT ]; then
            # The node is running, but too busy to answer in time (e.g. while syncing). Show that it is busy, and
            # check again next time, rather than waiting on more requests that would be slow too.
            DGB_STATUS="startingup"
            DGB_ERROR_MSG="Busy - waiting for it to respond..."
          elif [ "$DGB_BLOCKCOUNT_LOCAL" = "" ]; then
            DGB_STATUS="startingup"
            # scrape digibyte.conf
            scrape_digibyte_conf
            # query for digibyte network
            query_digibyte_chain
            # query for digibyte listening port
            query_digibyte_port
            # update rpc credentials
            query_digibyte_rpc
            DGB_TROUBLESHOOTING_MSG="1sec: running>startingup"
          fi
        fi
    fi

fi

# THE REST OF THIS ONLY RUNS NOTE IF THE PRIMARY DIGIBYTE NODE IS RUNNING
# (While holding its last figures, only the uptime moves on - worked out from its start time, without asking it.)
if [ "$DGB_STATUS" = "running" ] && [ "$dgb_hold" = "YES" ]; then
    dgb_start_checked=$TIME_NOW_UNIX
    get_dgb_node_uptime dgb
fi

if [ "$DGB_STATUS" = "running" ] && [ "$dgb_hold" != "YES" ]; then

  # This will update the blockchain sync progress every second until it is fully synced
  if [ "$DGB_BLOCKSYNC_PROGRESS" = "notsynced" ] || [ "$DGB_BLOCKSYNC_PROGRESS" = "" ]; then

    # The network's height from the peers (every 30 seconds while syncing - for the headers stage of the sync, and on
    # testnet for the progress too, see get_dgb_sync_value)
    if [ $(( SECONDS - ${dgb_network_height_at:--100} )) -ge 30 ]; then
        dgb_network_height_at=$SECONDS
        DGB_NETWORK_HEIGHT=$(get_dgb_network_height)
        dgb_is_reindexing "$DGB_SETTINGS_LOCATION/digibyted.pid"; DGB_REINDEXING=$REPLY
    fi

    # Get the DigiByte Core sync progress (mainnet, testnet, regtest, signet)
    dgb_sync_out=$(DGB_SYNC_NETWORK_HEIGHT=$DGB_NETWORK_HEIGHT DGB_SYNC_SHOW_HEADERS=YES get_dgb_sync_value)
    DGB_BLOCKSYNC_VALUE_QUERY=${dgb_sync_out%% *}
    DGB_HEADERS=""; [[ "$dgb_sync_out" == *" "* ]] && DGB_HEADERS=${dgb_sync_out#* }
 
    # Is the returned value numerical?
    re='^[0-9]+([.][0-9]+)?$'
    if ! [[ $DGB_BLOCKSYNC_VALUE_QUERY =~ $re ]] ; then
       DGB_BLOCKSYNC_VALUE_QUERY=""
    fi

    # Only update the variable, if a new value is found (saved to diginode.settings once a minute, not every second -
    # a sync takes days, and the saved value is only used when the Dashboard starts)
    if [ "$DGB_BLOCKSYNC_VALUE_QUERY" != "" ]; then
       DGB_BLOCKSYNC_VALUE=$DGB_BLOCKSYNC_VALUE_QUERY
       if [ $(( SECONDS - ${dgb_sync_saved:--100} )) -ge 60 ]; then
           dgb_sync_saved=$SECONDS
           sed -i -e "/^DGB_BLOCKSYNC_VALUE=/s|.*|DGB_BLOCKSYNC_VALUE=\"$DGB_BLOCKSYNC_VALUE\"|" $DGNT_SETTINGS_FILE
       fi
    fi

    # Time left (a rough estimate, for the SYNC HEADERS / SYNC BLOCKS row): headers while the headers are arriving,
    # otherwise the sync progress (in millionths of a %)
    if [[ "$DGB_NETWORK_HEIGHT" =~ ^[0-9]+$ ]] && [[ "$DGB_HEADERS" =~ ^[0-9]+$ ]] && [ "$DGB_REINDEXING" != "YES" ] && [ "$DGB_HEADERS" -lt $(( DGB_NETWORK_HEIGHT - 100 )) ]; then
        dgb_sync_eta dgb headers "$DGB_HEADERS" "$DGB_NETWORK_HEIGHT"
    elif [[ "$DGB_BLOCKSYNC_VALUE" =~ ^([0-9]+)\.([0-9]{8})$ ]]; then
        dgb_sync_eta dgb blocks $(( BASH_REMATCH[1] * 100000000 + 10#${BASH_REMATCH[2]} )) 100000000
    else
        REPLY=""
    fi
    DGB_SYNC_ETA=$REPLY

    # Calculate blockchain sync percentage
    if [ "$DGB_BLOCKSYNC_VALUE" = "" ] || [ "$DGB_BLOCKSYNC_VALUE" = "0" ]; then
        DGB_BLOCKSYNC_PERC="0.00"
    else
        DGB_BLOCKSYNC_PERC=$(echo "scale=2 ;$DGB_BLOCKSYNC_VALUE*100"|bc)
    fi

    # Round blockchain sync percentage to two decimal places
    DGB_BLOCKSYNC_PERC=$(printf "%.2f \n" $DGB_BLOCKSYNC_PERC)

    # Detect if the blockchain is fully synced
    if [ "$DGB_BLOCKSYNC_PERC" = "100.00 " ]; then
      DGB_BLOCKSYNC_PERC="100 "
      DGB_BLOCKSYNC_PROGRESS="synced"
    fi
    
  fi

  # query mempool data if the blockchain is synced and mempool feature is enabled
  if [[ ( "$DGB_BLOCKSYNC_PROGRESS" = "synced" && "$SM_DISPLAY_MAINNET_MEMPOOL" = "YES" && "$DGB_NETWORK_CURRENT" = "MAINNET" ) || ( "$DGB_BLOCKSYNC_PROGRESS" = "synced" && "$SM_DISPLAY_TESTNET_MEMPOOL" = "YES" && "$DGB_NETWORK_CURRENT" = "TESTNET" ) ]]; then
    get_dgb_mempool
    DGB_MEMPOOL_LOADED=$DGB_MEMPOOL_Q_LOADED
 
    if [ "$DGB_MEMPOOL_LOADED" = true ]; then
        DGB_MEMPOOL_TXES=$DGB_MEMPOOL_Q_TXES
        DGB_MEMPOOL_BYTES=$DGB_MEMPOOL_Q_BYTES
        DGB_MEMPOOL_TOTALFEE=$DGB_MEMPOOL_Q_TOTALFEE

        # The display counter will hide the mempool data if there are no transactions present at launch or after there 
        # have not been any for x seconds (where x is set by the SM_MEMPOOL_DISPLAY_TIMEOUT variable in diginode.settings).
        # Increment display counter, if it exists
        if [ "$DGB_MEMPOOL_DISPLAY_COUNTER" != "" ]; then
            DGB_MEMPOOL_DISPLAY_COUNTER=$((TIME_NOW_UNIX - DGB_MEMPOOL_DISPLAY_COUNTER_START))
        # If display counter does not exist (this is the first run) AND there are no transactions, set counter start to 60 seconds ago so it is hidden immediately
        elif [ "$DGB_MEMPOOL_DISPLAY_COUNTER" = "" ] && [ "$DGB_MEMPOOL_TXES" = 0 ]; then
            DGB_MEMPOOL_DISPLAY_COUNTER_START=$((TIME_NOW_UNIX - SM_MEMPOOL_DISPLAY_TIMEOUT))
            DGB_MEMPOOL_DISPLAY_COUNTER=$SM_MEMPOOL_DISPLAY_TIMEOUT
        fi
        # Initialize the display counter, or restart it if there is at least one transaction present
        if [ "$DGB_MEMPOOL_TXES" -gt 0 ] || [ "$DGB_MEMPOOL_DISPLAY_COUNTER" = "" ]; then
            DGB_MEMPOOL_DISPLAY_COUNTER_START=$TIME_NOW_UNIX
            DGB_MEMPOOL_DISPLAY_COUNTER=0
        fi
    fi
  fi

  # Get primary DigiByted Node Uptime (and when it was first online)
  get_dgb_node_uptime dgb

  # A wallet being rescanned (checked every 3 seconds), or an index being built on a synced node (every 10 seconds)
  if [ $(( SECONDS - ${dgb_rescan_checked:--100} )) -ge 3 ]; then
      dgb_rescan_checked=$SECONDS
      get_dgb_wallet_rescan
      DGB_RESCAN_PROGRESS=$DGB_RESCAN_Q_PROGRESS; DGB_RESCAN_WALLET=$DGB_RESCAN_Q_WALLET; DGB_RESCAN_SECS=$DGB_RESCAN_Q_SECS
  fi
  if [ "$DGB_BLOCKSYNC_PROGRESS" = "synced" ] && [ $(( SECONDS - ${dgb_index_checked:--100} )) -ge 10 ]; then
      dgb_index_checked=$SECONDS
      get_dgb_index_build
      DGB_INDEX_NAME=$DGB_INDEX_Q_NAME; DGB_INDEX_HEIGHT=$DGB_INDEX_Q_HEIGHT
  elif [ "$DGB_BLOCKSYNC_PROGRESS" != "synced" ]; then
      DGB_INDEX_NAME=""
  fi

  # Show port warning if connections are less than or equal to 7
  # (one getnetworkinfo call gives the total and the in/out counts)
  get_dgb_peer_counts
  [ -n "$DGB_PEERS_TOTAL" ] && DGB_CONNECTIONS=$DGB_PEERS_TOTAL    # (keep the last count if the node didn't answer)
  if [ "${DGB_CONNECTIONS:-0}" -le 8 ]; then
    DGB_CONNECTIONS_MSG="Warning: Low Connections!"
  fi
  if [ "${DGB_CONNECTIONS:-0}" -ge 9 ]; then
    DGB_CONNECTIONS_MSG="Max: $DGB_MAXCONNECTIONS"
  fi

  # Lookup incoming and outgoing connections
  if [ "$DGB_CONNECTIONS" != "" ]; then
    [ -n "$DGB_PEERS_IN_COUNT" ] && DGB_PEERS_IN=$DGB_PEERS_IN_COUNT
    [ -n "$DGB_PEERS_OUT_COUNT" ] && DGB_PEERS_OUT=$DGB_PEERS_OUT_COUNT

  fi

fi

# ------------------------------------------------------------------------------
#    UPDATE EVERY 1 SECOND - SECONDARY DIGIBYTE NODE 
# ------------------------------------------------------------------------------

# Check if secondary DigiByte Node is actually installed
if [ $DGB2_STATUS != "not_detected" ] && [ "$DGB_DUAL_NODE" = "YES" ]; then

    # Is digibyted running as a service?
    systemctl is-active --quiet digibyted-testnet && DGB2_STATUS="running" || DGB2_STATUS="stopped"

    # If digibyted is not running via the command line, check if digibyte-qt is running
    if [ "$DGB2_STATUS" = "stopped" ]; then
        DGB2_STATUS="stopped"
        DGB2_BLOCKSYNC_PROGRESS=""
        DGB2_ERROR_MSG=""
        RPC2_PORT=""
    fi

    # Move the spinner on, shown while the node is starting up or busy
    DGB2_SPINNER_I=$(( (${DGB2_SPINNER_I:-0} + 1) % 4 ))

    # Quick check that the node is answering. If it is running but too busy to answer in time (e.g. while syncing),
    # show that it is busy and don't ask it anything else this time round, so the Dashboard doesn't appear frozen.
    #
    # Grace period: while a node syncs it is often too busy to answer for a second or so (a time-out, or its request queue
    # is full and it turns requests away - "work queue depth exceeded"). If it was answering before, keep
    # showing its last figures (ask it nothing else this time) until it hasn't answered for 10 seconds in a row - only then
    # show it as busy. Otherwise the screen flickers between the node's figures and "not responding".
    dgb2_busy_now="NO"
    dgb2_hold="NO"
    if [ "$DGB2_STATUS" = "running" ]; then
        dgb2_probe=$($DGB_CLI $DGB_CLI_PROBE_TIMEOUT -testnet getblockcount 2>&1)
        if [[ "$dgb2_probe" =~ ^[0-9]+$ ]]; then
            dgb2_unanswered_since=""
        else
            [ -z "$dgb2_unanswered_since" ] && dgb2_unanswered_since=$SECONDS
            if [ -n "$DGB2_BLOCKCOUNT_LOCAL" ] && [ "$dgb2_was_answering" = "YES" ] && [ $(( SECONDS - dgb2_unanswered_since )) -lt 10 ]; then
                dgb2_hold="YES"
            elif [[ "$dgb2_probe" == *"timeout"* ]] || [[ "${dgb2_probe,,}" == *"work queue"* ]]; then
                dgb2_busy_now="YES"
                DGB2_STATUS="startingup"
                DGB2_ERROR_MSG="Busy - waiting for it to respond..."
            fi
        fi
    fi

    # If we think the secondary blockchain is running, check the blockcount (not while holding its last figures, see above)
    if [ "$DGB2_STATUS" = "running" ] && [ "$dgb2_hold" != "YES" ]; then

        # If the blockchain is not yet synced, get blockcount
        if [ "$DGB2_BLOCKSYNC_PROGRESS" = "" ] || [ "$DGB2_BLOCKSYNC_PROGRESS" = "notsynced" ]; then
          dgb_query_start=$SECONDS
          DGB2_BLOCKCOUNT_LOCAL=$(dgb_cli -testnet getblockcount 2>/dev/null)
          DGB2_BLOCKCOUNT_FORMATTED=$(printf "%'d" $DGB2_BLOCKCOUNT_LOCAL)

          # If we don't get a response, assume it is starting up
          if [ "$DGB2_BLOCKCOUNT_LOCAL" = "" ] && [ $((SECONDS - dgb_query_start)) -ge $DGB_RPC_TIMEOUT ]; then
            # The node is running, but too busy to answer in time (e.g. while syncing). Show that it is busy, and
            # check again next time, rather than waiting on more requests that would be slow too.
            DGB2_STATUS="startingup"
            DGB2_ERROR_MSG="Busy - waiting for it to respond..."
          elif [ "$DGB2_BLOCKCOUNT_LOCAL" = "" ]; then
            DGB2_STATUS="startingup"
            # scrape digibyte.conf
            scrape_digibyte_conf
            # query for digibyte network
            query_digibyte_chain
            # query for digibyte listening port
            query_digibyte_port
            # update rpc credentials
            query_digibyte_rpc
            DGB2_TROUBLESHOOTING_MSG="1sec: running>startingup"
          fi
        fi
    fi

fi

# THE REST OF THIS ONLY RUNS NOTE IF THE SECONDARY DIGIBYTE NODE IS RUNNING
# (While holding its last figures, only the uptime moves on - worked out from its start time, without asking it.)
if [ "$DGB2_STATUS" = "running" ] && [ "$DGB_DUAL_NODE" = "YES" ] && [ "$dgb2_hold" = "YES" ]; then
    dgb2_start_checked=$TIME_NOW_UNIX
    get_dgb_node_uptime dgb2 -testnet
fi

if [ "$DGB2_STATUS" = "running" ] && [ "$DGB_DUAL_NODE" = "YES" ] && [ "$dgb2_hold" != "YES" ]; then

  # This will update the blockchain sync progress every second until it is fully synced
  if [ "$DGB2_BLOCKSYNC_PROGRESS" = "notsynced" ] || [ "$DGB2_BLOCKSYNC_PROGRESS" = "" ]; then

    # Get the testnet sync progress
    # The network's height from the peers (every 30 seconds while syncing - see get_dgb_sync_value)
    if [ $(( SECONDS - ${dgb2_network_height_at:--100} )) -ge 30 ]; then
        dgb2_network_height_at=$SECONDS
        DGB2_NETWORK_HEIGHT=$(get_dgb_network_height -testnet)
        dgb_is_reindexing "$DGB_SETTINGS_LOCATION/digibyted-testnet.pid"; DGB2_REINDEXING=$REPLY
    fi
    dgb2_sync_out=$(DGB_SYNC_NETWORK_HEIGHT=$DGB2_NETWORK_HEIGHT DGB_SYNC_SHOW_HEADERS=YES get_dgb_sync_value -testnet)
    DGB2_BLOCKSYNC_VALUE_QUERY=${dgb2_sync_out%% *}
    DGB2_HEADERS=""; [[ "$dgb2_sync_out" == *" "* ]] && DGB2_HEADERS=${dgb2_sync_out#* }
 
    # Is the returned value numerical?
    re='^[0-9]+([.][0-9]+)?$'
    if ! [[ $DGB2_BLOCKSYNC_VALUE_QUERY =~ $re ]] ; then
       DGB2_BLOCKSYNC_VALUE_QUERY=""
    fi

    # Only update the variable, if a new value is found (saved to diginode.settings once a minute, not every second -
    # a sync takes days, and the saved value is only used when the Dashboard starts)
    if [ "$DGB2_BLOCKSYNC_VALUE_QUERY" != "" ]; then
       DGB2_BLOCKSYNC_VALUE=$DGB2_BLOCKSYNC_VALUE_QUERY
       if [ $(( SECONDS - ${dgb2_sync_saved:--100} )) -ge 60 ]; then
           dgb2_sync_saved=$SECONDS
           sed -i -e "/^DGB2_BLOCKSYNC_VALUE=/s|.*|DGB2_BLOCKSYNC_VALUE=\"$DGB2_BLOCKSYNC_VALUE\"|" $DGNT_SETTINGS_FILE
       fi
    fi

    # Time left (a rough estimate, for the SYNC HEADERS / SYNC BLOCKS row): headers while the headers are arriving,
    # otherwise the sync progress (in millionths of a %)
    if [[ "$DGB2_NETWORK_HEIGHT" =~ ^[0-9]+$ ]] && [[ "$DGB2_HEADERS" =~ ^[0-9]+$ ]] && [ "$DGB2_REINDEXING" != "YES" ] && [ "$DGB2_HEADERS" -lt $(( DGB2_NETWORK_HEIGHT - 100 )) ]; then
        dgb_sync_eta dgb2 headers "$DGB2_HEADERS" "$DGB2_NETWORK_HEIGHT"
    elif [[ "$DGB2_BLOCKSYNC_VALUE" =~ ^([0-9]+)\.([0-9]{8})$ ]]; then
        dgb_sync_eta dgb2 blocks $(( BASH_REMATCH[1] * 100000000 + 10#${BASH_REMATCH[2]} )) 100000000
    else
        REPLY=""
    fi
    DGB2_SYNC_ETA=$REPLY

    # Calculate blockchain sync percentage
    if [ "$DGB2_BLOCKSYNC_VALUE" = "" ] || [ "$DGB2_BLOCKSYNC_VALUE" = "0" ]; then
        DGB2_BLOCKSYNC_PERC="0.00"
    else
        DGB2_BLOCKSYNC_PERC=$(echo "scale=2 ;$DGB2_BLOCKSYNC_VALUE*100"|bc)
    fi

    # Round blockchain sync percentage to two decimal places
    DGB2_BLOCKSYNC_PERC=$(printf "%.2f \n" $DGB2_BLOCKSYNC_PERC)

    # Detect if the blockchain is fully synced
    if [ "$DGB2_BLOCKSYNC_PERC" = "100.00 " ]; then
      DGB2_BLOCKSYNC_PERC="100 "
      DGB2_BLOCKSYNC_PROGRESS="synced"
    fi
    
  fi

    # query mempool data if the testnet blockchain is synced and mempool feature is enabled
      if [[ "$DGB2_BLOCKSYNC_PROGRESS" = "synced" && "$SM_DISPLAY_TESTNET_MEMPOOL" = "YES" ]]; then
        get_dgb_mempool -testnet
        DGB2_MEMPOOL_LOADED=$DGB_MEMPOOL_Q_LOADED
     
        if [ "$DGB2_MEMPOOL_LOADED" = true ]; then
            DGB2_MEMPOOL_TXES=$DGB_MEMPOOL_Q_TXES
            DGB2_MEMPOOL_BYTES=$DGB_MEMPOOL_Q_BYTES
            DGB2_MEMPOOL_TOTALFEE=$DGB_MEMPOOL_Q_TOTALFEE

            # The display counter will hide the mempool data if there are no transactions present at launch or after there 
            # have not been any for x seconds (where x is set by the SM_MEMPOOL_DISPLAY_TIMEOUT variable in diginode.settings).
            
            # Update display counter, if it exists
            if [ "$DGB2_MEMPOOL_DISPLAY_COUNTER" != "" ]; then
                DGB2_MEMPOOL_DISPLAY_COUNTER=$((TIME_NOW_UNIX - DGB2_MEMPOOL_DISPLAY_COUNTER_START))
            # If display counter does not exist (this is the first run) AND there are no transactions, set display counter to 60 so it is hidden
            elif [ "$DGB2_MEMPOOL_DISPLAY_COUNTER" = "" ] && [ "$DGB2_MEMPOOL_TXES" = 0 ]; then
                DGB2_MEMPOOL_DISPLAY_COUNTER_START=$((TIME_NOW_UNIX - SM_MEMPOOL_DISPLAY_TIMEOUT))
                DGB2_MEMPOOL_DISPLAY_COUNTER=$SM_MEMPOOL_DISPLAY_TIMEOUT
            fi
            # Initialize the display counter, or restart it if there is at least one transaction present
            if [ "$DGB2_MEMPOOL_TXES" -gt 0 ] || [ "$DGB2_MEMPOOL_DISPLAY_COUNTER" = "" ]; then
                DGB2_MEMPOOL_DISPLAY_COUNTER_START=$TIME_NOW_UNIX
                DGB2_MEMPOOL_DISPLAY_COUNTER=0
            fi

        fi
      fi

  # Get secondary DigiByted Node Uptime (and when it was first online)
  get_dgb_node_uptime dgb2 -testnet

  # A wallet being rescanned (checked every 3 seconds), or an index being built on a synced node (every 10 seconds)
  if [ $(( SECONDS - ${dgb2_rescan_checked:--100} )) -ge 3 ]; then
      dgb2_rescan_checked=$SECONDS
      get_dgb_wallet_rescan -testnet
      DGB2_RESCAN_PROGRESS=$DGB_RESCAN_Q_PROGRESS; DGB2_RESCAN_WALLET=$DGB_RESCAN_Q_WALLET; DGB2_RESCAN_SECS=$DGB_RESCAN_Q_SECS
  fi
  if [ "$DGB2_BLOCKSYNC_PROGRESS" = "synced" ] && [ $(( SECONDS - ${dgb2_index_checked:--100} )) -ge 10 ]; then
      dgb2_index_checked=$SECONDS
      get_dgb_index_build -testnet
      DGB2_INDEX_NAME=$DGB_INDEX_Q_NAME; DGB2_INDEX_HEIGHT=$DGB_INDEX_Q_HEIGHT
  elif [ "$DGB2_BLOCKSYNC_PROGRESS" != "synced" ]; then
      DGB2_INDEX_NAME=""
  fi

# Show port warning if connections are less than or equal to 7
  # (one getnetworkinfo call gives the total and the in/out counts)
  get_dgb_peer_counts -testnet
  [ -n "$DGB_PEERS_TOTAL" ] && DGB2_CONNECTIONS=$DGB_PEERS_TOTAL    # (keep the last count if the node didn't answer)
  if [ "${DGB2_CONNECTIONS:-0}" -le 8 ]; then
    DGB2_CONNECTIONS_MSG="Warning: Low Connections!"
  fi
  if [ "${DGB2_CONNECTIONS:-0}" -ge 9 ]; then
    DGB2_CONNECTIONS_MSG="Max: $DGB2_MAXCONNECTIONS"
  fi

  # Lookup incoming and outgoing connections
  if [ "$DGB2_CONNECTIONS" != "" ]; then
    [ -n "$DGB_PEERS_IN_COUNT" ] && DGB2_PEERS_IN=$DGB_PEERS_IN_COUNT
    [ -n "$DGB_PEERS_OUT_COUNT" ] && DGB2_PEERS_OUT=$DGB_PEERS_OUT_COUNT

  fi

fi

# Was each node answering this time? (The grace period above only applies to a node that was answering before.)
if [ "$DGB_STATUS" = "running" ] && [ "$dgb_hold" != "YES" ] && [ -n "$DGB_BLOCKCOUNT_LOCAL" ]; then dgb_was_answering="YES"; elif [ "$dgb_hold" != "YES" ]; then dgb_was_answering="NO"; fi
if [ "$DGB2_STATUS" = "running" ] && [ "$dgb2_hold" != "YES" ] && [ -n "$DGB2_BLOCKCOUNT_LOCAL" ]; then dgb2_was_answering="YES"; elif [ "$dgb2_hold" != "YES" ]; then dgb2_was_answering="NO"; fi

# A node that isn't running: forget when it started, so its uptime starts again from its next start
[ "$DGB_STATUS" != "running" ] && dgb_start_time=""
[ "$DGB2_STATUS" != "running" ] && dgb2_start_time=""

# ------------------------------------------------------------------------------
#    Run once every 10 seconds
#    Every 10 seconds lookup the latest block from the online block exlorer to calculate sync progress.
# ------------------------------------------------------------------------------

TIME_DIF_10SEC=$(($TIME_NOW_UNIX-$SAVED_TIME_10SEC))

if [ $TIME_DIF_10SEC -ge 10 ] && [ "$dgb_hold" != "YES" ] && [ "$dgb2_hold" != "YES" ]; then # (waits while a node is being held - see the grace period above)

    if [ "$STARTUP_LOOP" = true ]; then
        printf "%b Updating Status: 10 Second Loop...\\n" "${INFO}"
    fi


    # PRIMARY DIGIBYTE NODE ---->

    # Check if primary DigiByte Node is successfully responding to requests yet while starting up. If not, get the current error.
    if [ "$DGB_STATUS" = "startingup" ]; then

        # Refresh diginode.settings to get the latest value of DGB_VER_LOCAL
        source $DGNT_SETTINGS_FILE

        # Are we running a pre-release or a release version of DigiByte Core?
        if [ "$DGB_PRERELEASE" = "NO" ]; then
            DGB_VER_GITHUB=$DGB_VER_RELEASE
        elif [ "$DGB_PRERELEASE" = "YES" ] && [ "$DGB_VER_PRERELEASE" = "" ]; then
            DGB_VER_GITHUB=$DGB_VER_RELEASE
        elif [ "$DGB_PRERELEASE" = "YES" ]; then
            DGB_VER_GITHUB=$DGB_VER_PRERELEASE
        fi
      
        # Query if digibyte has finished starting up. Display error. Send success to null.
        # If the quick check above just timed out, we already know the node is busy - don't ask it again
        if [ "$dgb_busy_now" = "YES" ]; then
            is_dgb_live_query="$dgb_probe"
        else
            is_dgb_live_query=$($DGB_CLI $DGB_CLI_PROBE_TIMEOUT getblockcount 2>&1 1>/dev/null)
        fi
        if [ "$is_dgb_live_query" != "" ]; then
            DGB_ERROR_MSG=$(echo $is_dgb_live_query | cut -d ':' -f3)
            # (a node turning requests away because its request queue is full is busy, not starting up)
            [[ "${DGB_ERROR_MSG,,}" == *"work queue"* ]] && DGB_ERROR_MSG="Busy - waiting for it to respond..."
            clean_dgb_error_msg
        else
            TROUBLESHOOTING_MSG="10sec: startingup > running"
            DGB_STATUS="running"

            # scrape digibyte.conf
            scrape_digibyte_conf

            # query for digibyte network
            query_digibyte_chain

            # query for digibyte listening port
            query_digibyte_port

            # update max connections
            query_digibyte_maxconnections

            # update rpc credentials
            query_digibyte_rpc

        fi

    fi

    # Update local block count every 10 seconds (approx once per block)
    # Is digibyted in the process of starting up, and not ready to respond to requests?
    if [ "$DGB_STATUS" = "running" ] && [ "$DGB_BLOCKSYNC_PROGRESS" = "synced" ]; then
        dgb_query_start=$SECONDS
        DGB_BLOCKCOUNT_LOCAL=$(dgb_cli getblockcount 2>/dev/null)
        DGB_BLOCKCOUNT_FORMATTED=$(printf "%'d" $DGB_BLOCKCOUNT_LOCAL)
        if [ "$DGB_BLOCKCOUNT_LOCAL" = "" ] && [ $((SECONDS - dgb_query_start)) -ge $DGB_RPC_TIMEOUT ]; then
            # The node is running, but too busy to answer in time (e.g. while syncing). Show that it is busy, and
            # check again next time, rather than waiting on more requests that would be slow too.
            DGB_STATUS="startingup"
            DGB_ERROR_MSG="Busy - waiting for it to respond..."
        elif [ "$DGB_BLOCKCOUNT_LOCAL" = "" ]; then
            DGB_STATUS="startingup"
            DGB_LISTEN_PORT=""
            # scrape digibyte.conf
            scrape_digibyte_conf
            # query for digibyte network
            query_digibyte_chain
            # query for digibyte listening port
            query_digibyte_port
            # update rpc credentials
            query_digibyte_rpc
            DGB_TROUBLESHOOTING_MSG="10sec: running > startingup"
        else
            # Get the algo used for the current block (mainnet or testnet)
            if [ "$DGB_NETWORK_CURRENT" = "TESTNET" ]; then
                DGB_BLOCK_CURRENT_ALGO=$(tail $DGB_SETTINGS_LOCATION/$DGB_TESTNET_DIR/debug.log 2>/dev/null | grep $DGB_BLOCKCOUNT_LOCAL | cut -d'(' -f 2 | cut -d')' -f 1)
            else
                DGB_BLOCK_CURRENT_ALGO=$(tail $DGB_SETTINGS_LOCATION/debug.log 2>/dev/null | grep $DGB_BLOCKCOUNT_LOCAL | cut -d'(' -f 2 | cut -d')' -f 1)
            fi
        fi
    fi



    # If there is a new DigiByte Core release available, check every 10 seconds until it has been installed
    if [ $DGB_STATUS = "running" ]; then

      if [ "$DGB_VER_LOCAL_CHECK_FREQ" = "" ] || [ "$DGB_VER_LOCAL_CHECK_FREQ" = "10secs" ] || [ "$DGB_VER_LOCAL_CHECK_FREQ" = "15secs" ]; then

        # Refresh diginode.settings to get the latest value of DGB_VER_LOCAL
        source $DGNT_SETTINGS_FILE

        # Query current version number of DigiByte Core, and write to diginode.settings (unless running pre-release version)
        if [ "$DGB_PRERELEASE" = "NO" ]; then
            DGB_VER_LOCAL_QUERY=$(dgb_cli getnetworkinfo 2>/dev/null | grep subversion | cut -d ':' -f3 | cut -d '/' -f1)
            if [ "$DGB_VER_LOCAL_QUERY" != "" ]; then
              DGB_VER_LOCAL=$DGB_VER_LOCAL_QUERY
              sed -i -e "/^DGB_VER_LOCAL=/s|.*|DGB_VER_LOCAL=\"$DGB_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
            fi
        fi

        # Are we running a pre-release or a release version of DigiByte Core?
        if [ "$DGB_PRERELEASE" = "NO" ]; then
            DGB_VER_GITHUB=$DGB_VER_RELEASE
        elif [ "$DGB_PRERELEASE" = "YES" ] && [ "$DGB_VER_PRERELEASE" = "" ]; then
            DGB_VER_GITHUB=$DGB_VER_RELEASE
        elif [ "$DGB_PRERELEASE" = "YES" ]; then
            DGB_VER_GITHUB=$DGB_VER_PRERELEASE
        fi

          # If there is actually a local version of DigiByte Core, and a stored remote version, check for an update
          if [ "$DGB_VER_LOCAL" != "" ] && [ "$DGB_VER_GITHUB" != "" ]; then

                dgb_update_status=$(is_dgb_newer_version "$DGB_VER_LOCAL" "$DGB_VER_GITHUB")

              if [ "$dgb_update_status" = "update_available" ]; then
                DGB_UPDATE_AVAILABLE="yes"
              else
                DGB_UPDATE_AVAILABLE="no"
              fi
          fi

      fi

    fi


    # SECONDARY DIGIBYTE NODE ---->

    if [ "$DGB_DUAL_NODE" = "YES" ]; then

        # Check if secondary DigiByte Node is successfully responding to requests yet while starting up. If not, get the current error.
        if [ "$DGB2_STATUS" = "startingup" ]; then

            # Refresh diginode.settings to get the latest value of DGB_VER_LOCAL
            source $DGNT_SETTINGS_FILE

            # Are we running a pre-release or a release version of DigiByte Core?
            if [ "$DGB_PRERELEASE" = "NO" ]; then
                DGB_VER_GITHUB=$DGB_VER_RELEASE
            elif [ "$DGB_PRERELEASE" = "YES" ] && [ "$DGB_VER_PRERELEASE" = "" ]; then
                DGB_VER_GITHUB=$DGB_VER_RELEASE
            elif [ "$DGB_PRERELEASE" = "YES" ]; then
                DGB_VER_GITHUB=$DGB_VER_PRERELEASE
            fi
          
            # Query if digibyte has finished starting up. Display error. Send success to null.
            # If the quick check above just timed out, we already know the node is busy - don't ask it again
            if [ "$dgb2_busy_now" = "YES" ]; then
                is_dgb2_live_query="$dgb2_probe"
            else
                is_dgb2_live_query=$($DGB_CLI $DGB_CLI_PROBE_TIMEOUT -testnet getblockcount 2>&1 1>/dev/null)
            fi
            if [ "$is_dgb2_live_query" != "" ]; then
                DGB2_ERROR_MSG=$(echo $is_dgb2_live_query | cut -d ':' -f3)
                # (a node turning requests away because its request queue is full is busy, not starting up)
                [[ "${DGB2_ERROR_MSG,,}" == *"work queue"* ]] && DGB2_ERROR_MSG="Busy - waiting for it to respond..."
                clean_dgb_error_msg
            else
                DGB2_TROUBLESHOOTING_MSG="10sec: startingup > running"
                DGB2_STATUS="running"

                # if the primary node is running, we have just run all these checks so we don't need to do it again in the same loop
                if [ "$DGB_STATUS" != "running" ] && [ "$DGB_STATUS" != "startingup" ]; then

                    # scrape digibyte.conf
                    scrape_digibyte_conf

                    # query for digibyte network
                    query_digibyte_chain

                    # query for digibyte listening port
                    query_digibyte_port

                    # update max connections
                    query_digibyte_maxconnections

                    # update rpc credentials
                    query_digibyte_rpc

                fi

            fi

        fi

        # Update local block count every 10 seconds (approx once per block)
        # Is digibyted in the process of starting up, and not ready to respond to requests?
        if [ "$DGB2_STATUS" = "running" ] && [ "$DGB2_BLOCKSYNC_PROGRESS" = "synced" ]; then
            dgb_query_start=$SECONDS
            DGB2_BLOCKCOUNT_LOCAL=$(dgb_cli -testnet getblockcount 2>/dev/null)
            DGB2_BLOCKCOUNT_FORMATTED=$(printf "%'d" $DGB2_BLOCKCOUNT_LOCAL)
            if [ "$DGB2_BLOCKCOUNT_LOCAL" = "" ] && [ $((SECONDS - dgb_query_start)) -ge $DGB_RPC_TIMEOUT ]; then
                # The node is running, but too busy to answer in time (e.g. while syncing). Show that it is busy, and
                # check again next time, rather than waiting on more requests that would be slow too.
                DGB2_STATUS="startingup"
                DGB2_ERROR_MSG="Busy - waiting for it to respond..."
            elif [ "$DGB2_BLOCKCOUNT_LOCAL" = "" ]; then
                DGB2_STATUS="startingup"
                DGB2_LISTEN_PORT=""
                # scrape digibyte.conf
                scrape_digibyte_conf
                # query for digibyte network
                query_digibyte_chain
                # query for digibyte listening port
                query_digibyte_port
                # update rpc credentials
                query_digibyte_rpc
                DGB2_TROUBLESHOOTING_MSG="10sec: running > startingup"
            else
                # Get the algo used for the current block (mainnet or testnet)
                DGB2_BLOCK_CURRENT_ALGO=$(tail $DGB_SETTINGS_LOCATION/$DGB_TESTNET_DIR/debug.log 2>/dev/null | grep $DGB2_BLOCKCOUNT_LOCAL | cut -d'(' -f 2 | cut -d')' -f 1)
            fi
        fi



        # If there is a new DigiByte Core release available, check every 10 seconds until it has been installed
        # Only run this check if the primary DigiByte Node is not running, since it will check this above
        if [ $DGB2_STATUS = "running" ] && [ $DGB_STATUS != "running" ]; then

          if [ "$DGB_VER_LOCAL_CHECK_FREQ" = "" ] || [ "$DGB_VER_LOCAL_CHECK_FREQ" = "10secs" ] || [ "$DGB_VER_LOCAL_CHECK_FREQ" = "15secs" ]; then

            # Refresh diginode.settings to get the latest value of DGB_VER_LOCAL
            source $DGNT_SETTINGS_FILE

            # Query current version number of DigiByte Core, and write to diginode.settings (unless running pre-release version)
            if [ "$DGB_PRERELEASE" = "NO" ]; then
                DGB_VER_LOCAL_QUERY=$(dgb_cli -testnet getnetworkinfo 2>/dev/null | grep subversion | cut -d ':' -f3 | cut -d '/' -f1)
                if [ "$DGB_VER_LOCAL_QUERY" != "" ]; then
                  DGB_VER_LOCAL=$DGB_VER_LOCAL_QUERY
                  sed -i -e "/^DGB_VER_LOCAL=/s|.*|DGB_VER_LOCAL=\"$DGB_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
                fi
            fi

            # Are we running a pre-release or a release version of DigiByte Core?
            if [ "$DGB_PRERELEASE" = "NO" ]; then
                DGB_VER_GITHUB=$DGB_VER_RELEASE
            elif [ "$DGB_PRERELEASE" = "YES" ] && [ "$DGB_VER_PRERELEASE" = "" ]; then
                DGB_VER_GITHUB=$DGB_VER_RELEASE
            elif [ "$DGB_PRERELEASE" = "YES" ]; then
                DGB_VER_GITHUB=$DGB_VER_PRERELEASE
            fi



            # Compare current DigiByte Core version with Github version to know if there is a new version available
            dgb_update_status=$(is_dgb_newer_version "$DGB_VER_LOCAL" "$DGB_VER_GITHUB")
            if [ "$dgb_update_status" = "update_available" ]; then
                DGB_UPDATE_AVAILABLE="yes"
            else
                DGB_VER_LOCAL_CHECK_FREQ="daily"
                sed -i -e "/^DGB_VER_LOCAL_CHECK_FREQ=/s|.*|DGB_VER_LOCAL_CHECK_FREQ=\"$DGB_VER_LOCAL_CHECK_FREQ\"|" $DGNT_SETTINGS_FILE
                DGB_UPDATE_AVAILABLE="no"
            fi

          fi

        fi

    fi


    # update external IP if it is offline
    if [ "$IP4_EXTERNAL" = "OFFLINE" ]; then

        # Check if the DigiNode has gone offline
        wget -q --connect-timeout=0.5 --spider http://google.com
        if [ $? -eq 0 ]; then

            IP4_EXTERNAL_QUERY=$(dig @resolver4.opendns.com myip.opendns.com +short 2>/dev/null)
            if [ $IP4_EXTERNAL_QUERY != "" ]; then
                IP4_EXTERNAL=$IP4_EXTERNAL_QUERY
                sed -i -e "/^IP4_EXTERNAL=/s|.*|IP4_EXTERNAL=\"$IP4_EXTERNAL\"|" $DGNT_SETTINGS_FILE
            fi

            IP6_EXTERNAL_QUERY=$(curl -6 --max-time 4 -sfL icanhazip.com)
            if [ "$IP6_EXTERNAL_QUERY" != "" ]; then
                IP6_EXTERNAL=$IP6_EXTERNAL_QUERY
                sed -i -e "/^IP6_EXTERNAL=/s|.*|IP6_EXTERNAL=\"$IP6_EXTERNAL\"|" $DGNT_SETTINGS_FILE
            else
                IP6_EXTERNAL=""
                sed -i -e "/^IP6_EXTERNAL=/s|.*|IP6_EXTERNAL=\"\"|" $DGNT_SETTINGS_FILE
            fi

        fi

    fi

    # update external IP, unless it is offline
    if [ "$IP4_INTERNAL" = "OFFLINE" ]; then

          IP4_INTERNAL_QUERY=$(ip -6 addr show scope global | grep -Eo 'inet6 ([a-f0-9:]+)' | awk '{print $2}' | head -n 1)
          if [ $IP4_INTERNAL_QUERY != "" ]; then
            IP4_INTERNAL=$IP4_INTERNAL_QUERY
            sed -i -e "/^IP4_INTERNAL=/s|.*|IP4_INTERNAL=\"$IP4_INTERNAL\"|" $DGNT_SETTINGS_FILE
          else
            IP4_INTERNAL="OFFLINE"
            sed -i -e "/^IP4_INTERNAL=/s|.*|IP4_INTERNAL=\"OFFLINE\"|" $DGNT_SETTINGS_FILE
          fi

          IP6_LINKLOCAL_QUERY=$(ip -6 addr show | grep 'inet6 fe80:' | awk '{print $2}' | cut -d/ -f1 | head -n 1)
          if [ $IP6_ULA_QUERY != "" ]; then
            IP6_LINKLOCAL=$IP6_LINKLOCAL_QUERY
            sed -i -e "/^IP6_LINKLOCAL=/s|.*|IP6_LINKLOCAL=\"$IP6_LINKLOCAL\"|" $DGNT_SETTINGS_FILE
          else
            IP6_LINKLOCAL=""
            sed -i -e "/^IP6_LINKLOCAL=/s|.*|IP6_LINKLOCAL=\"\"|" $DGNT_SETTINGS_FILE
          fi

          IP6_ULA_QUERY=$(ip -6 addr show | grep -E 'inet6 fd[0-9a-f]{2}:' | awk '{print $2}' | cut -d/ -f1 | head -n 1)
          if [ $IP6_ULA_QUERY != "" ]; then
            IP6_ULA=$IP6_ULA_QUERY
            sed -i -e "/^IP6_ULA=/s|.*|IP6_ULA=\"$IP6_ULA\"|" $DGNT_SETTINGS_FILE
          else
            IP6_ULA=""
            sed -i -e "/^IP6_ULA=/s|.*|IP6_ULA=\"\"|" $DGNT_SETTINGS_FILE
          fi

          IP6_GUA_QUERY=$(ip -6 addr show scope global | grep -Eo 'inet6 ([a-f0-9:]+)' | awk '{print $2}' | head -n 1)
          if [ $IP6_GUA_QUERY != "" ]; then
            IP6_GUA=$IP6_GUA_QUERY
            sed -i -e "/^IP6_GUA=/s|.*|IP6_GUA=\"$IP6_GUA\"|" $DGNT_SETTINGS_FILE
          else
            IP6_GUA=""
            sed -i -e "/^IP6_GUA=/s|.*|IP6_GUA=\"\"|" $DGNT_SETTINGS_FILE
          fi

    fi

    # Lookup disk usage, and store in diginode.settings if present. The free space is checked every 10 seconds (it
    # matters while the blockchain is syncing); the blockchain folder sizes (du, slow) once a minute.
    if [ $(( TIME_NOW_UNIX - ${disk_usage_full_at:-0} )) -ge 60 ]; then
        disk_usage_full_at=$TIME_NOW_UNIX
        update_disk_usage
    else
        update_disk_usage quick
    fi

    # Query the DigiAsset Node console
    update_dga_console

    # Check if tor is running, and if either DigiByte node is running on it
    if [ $DGB_STATUS = "running" ] || [ $DGB2_STATUS = "running" ]; then
        systemctl is-active --quiet tor && TOR_STATUS="running" || TOR_STATUS="not_running"
    fi
    if [ "$DGB_STATUS" = "running" ]; then

        get_dgb_onion_address
        if [ -n "$REPLY" ]; then
            DGB_TOR="on"
            DGB_ONION_ADDRESS=$REPLY
        else
            DGB_TOR="off"
            DGB_ONION_ADDRESS=""
        fi
    else
        DGB_ONION_ADDRESS=""
    fi
    if [ "$DGB2_STATUS" = "running" ]; then
        
        get_dgb_onion_address -testnet
        if [ -n "$REPLY" ]; then
            DGB2_TOR="on"
            DGB2_ONION_ADDRESS=$REPLY
        else
            DGB2_TOR="off"
            DGB2_ONION_ADDRESS=""
        fi
    else
        DGB2_ONION_ADDRESS=""
    fi

    SAVED_TIME_10SEC="$(date +%s)"
    sed -i -e "/^SAVED_TIME_10SEC=/s|.*|SAVED_TIME_10SEC=\"$(date +%s)\"|" $DGNT_SETTINGS_FILE
fi


# ------------------------------------------------------------------------------
#    Run once every 1 minute
#    Every minute lookup the latest block from the online block exlorer to calculate sync progress.
# ------------------------------------------------------------------------------

TIME_DIF_1MIN=$(($TIME_NOW_UNIX-$SAVED_TIME_1MIN))

if [ $TIME_DIF_1MIN -ge 60 ] && [ "$dgb_hold" != "YES" ] && [ "$dgb2_hold" != "YES" ]; then # (waits while a node is being held)

    if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Updating Status: 1 Minute Loop...\\n" "${INFO}"
    fi


    # PRIMARY DIGIBYTE NODE ---->

    # Update primary DigiByte Node sync progress every minute, if it is running
    if [ "$DGB_STATUS" = "running" ]; then

        # query for digibyte listening port
        query_digibyte_port

        # Lookup sync progress value from debug.log. Use previous saved value if no value is found.
        if [ "$DGB_BLOCKSYNC_PROGRESS" = "synced" ]; then

            # Get the DigiByte Core sync progress (mainnet, testnet, regtest, signet)
            DGB_BLOCKSYNC_VALUE_QUERY=$(DGB_SYNC_NETWORK_HEIGHT=$DGB_NETWORK_HEIGHT get_dgb_sync_value)
         
            # Is the returned value numerical?
            re='^[0-9]+([.][0-9]+)?$'
            if ! [[ $DGB_BLOCKSYNC_VALUE_QUERY =~ $re ]] ; then
               DGB_BLOCKSYNC_VALUE_QUERY=""
            fi

            # Ok, we got a number back. Update the variable.
            if [ "$DGB_BLOCKSYNC_VALUE_QUERY" != "" ]; then
               DGB_BLOCKSYNC_VALUE=$DGB_BLOCKSYNC_VALUE_QUERY
               sed -i -e "/^DGB_BLOCKSYNC_VALUE=/s|.*|DGB_BLOCKSYNC_VALUE=\"$DGB_BLOCKSYNC_VALUE\"|" $DGNT_SETTINGS_FILE
            fi

            # Calculate blockchain sync percentage
            DGB_BLOCKSYNC_PERC=$(echo "scale=2 ;$DGB_BLOCKSYNC_VALUE*100"|bc)

            # Round blockchain sync percentage to two decimal places
            DGB_BLOCKSYNC_PERC=$(printf "%.2f \n" $DGB_BLOCKSYNC_PERC)

            # If it's at 100.00, get rid of the decimal zeros
            if [ "$DGB_BLOCKSYNC_PERC" = "100.00 " ]; then
              DGB_BLOCKSYNC_PERC="100 "
            fi

            # Check if sync progress is not 100%
            if [ "$DGB_BLOCKSYNC_PERC" = "100 " ]; then
                DGB_BLOCKSYNC_PROGRESS="synced"
                if [ "$SM_DISPLAY_BALANCE" = "YES" ] && [ "$DGB_WALLET_STATUS" = "enabled" ]; then
                    # get the wallet balance
                    get_dgb_wallet_balance
                fi
            else
               DGB_BLOCKSYNC_PROGRESS="notsynced"
               WALLET_BALANCE=""
            fi

        fi

    fi


   # SECONDARY DIGIBYTE NODE ---->

    # Update secondary DigiByte Node sync progress every minute, if it is running
    if [ "$DGB2_STATUS" = "running" ] && [ "$DGB_DUAL_NODE" = "YES" ]; then

        # if the primary node is running, we have just run all this checks so we don't need to do it again in the same loop
        if [ "$DGB_STATUS" != "running" ]; then
            # query for digibyte listening port
            query_digibyte_port
        fi

        # Lookup sync progress value from debug.log. Use previous saved value if no value is found.
        if [ "$DGB2_BLOCKSYNC_PROGRESS" = "synced" ]; then

            # Lookup the sync progress value from debug.log for testnet
            DGB2_BLOCKSYNC_VALUE_QUERY=$(DGB_SYNC_NETWORK_HEIGHT=$DGB2_NETWORK_HEIGHT get_dgb_sync_value -testnet)
         
            # Is the returned value numerical?
            re='^[0-9]+([.][0-9]+)?$'
            if ! [[ $DGB2_BLOCKSYNC_VALUE_QUERY =~ $re ]] ; then
               DGB2_BLOCKSYNC_VALUE_QUERY=""
            fi

            # Ok, we got a number back. Update the variable.
            if [ "$DGB2_BLOCKSYNC_VALUE_QUERY" != "" ]; then
               DGB2_BLOCKSYNC_VALUE=$DGB2_BLOCKSYNC_VALUE_QUERY
               sed -i -e "/^DGB2_BLOCKSYNC_VALUE=/s|.*|DGB2_BLOCKSYNC_VALUE=\"$DGB2_BLOCKSYNC_VALUE\"|" $DGNT_SETTINGS_FILE
            fi

            # Calculate blockchain sync percentage
            DGB2_BLOCKSYNC_PERC=$(echo "scale=2 ;$DGB2_BLOCKSYNC_VALUE*100"|bc)

            # Round blockchain sync percentage to two decimal places
            DGB2_BLOCKSYNC_PERC=$(printf "%.2f \n" $DGB2_BLOCKSYNC_PERC)

            # If it's at 100.00, get rid of the decimal zeros
            if [ "$DGB2_BLOCKSYNC_PERC" = "100.00 " ]; then
              DGB2_BLOCKSYNC_PERC="100 "
            fi

            # Check if sync progress is not 100%
            if [ "$DGB2_BLOCKSYNC_PERC" = "100 " ]; then
                DGB2_BLOCKSYNC_PROGRESS="synced"
                if [ "$SM_DISPLAY_BALANCE" = "YES" ] && [ "$DGB_WALLET_STATUS" = "enabled" ]; then
                    # get the wallet balance
                    get_dgb2_wallet_balance
                fi
            else
               DGB2_BLOCKSYNC_PROGRESS="notsynced"
               WALLET_BALANCE=""
            fi

        fi

    fi

    # Choose a new random DigiFact
    digifact_randomize

    # update internal IP, unless it is offline
    if [ "$IP4_INTERNAL" != "OFFLINE" ]; then

          IP4_INTERNAL_QUERY=$(ip a | grep -Eo 'inet (addr:)?([0-9]*\.){3}[0-9]*' 2>/dev/null| grep -Eo '([0-9]*\.){3}[0-9]*' | grep -v '127.0.0.1' | head -n 1)
          if [ "$IP4_INTERNAL_QUERY" != "" ]; then
            IP4_INTERNAL=$IP4_INTERNAL_QUERY
            sed -i -e "/^IP4_INTERNAL=/s|.*|IP4_INTERNAL=\"$IP4_INTERNAL\"|" $DGNT_SETTINGS_FILE
          else
            IP4_INTERNAL="OFFLINE"
            sed -i -e "/^IP4_INTERNAL=/s|.*|IP4_INTERNAL=\"OFFLINE\"|" $DGNT_SETTINGS_FILE
          fi

        # update IP6 link-local address and save to settings file
        IP6_LINKLOCAL_QUERY=$(ip -6 addr show | grep 'inet6 fe80:' | awk '{print $2}' | cut -d/ -f1 | head -n 1)
        if [ "$IP6_LINKLOCAL_QUERY" != "" ]; then
            IP6_LINKLOCAL=$IP6_LINKLOCAL_QUERY
            sed -i -e "/^IP6_LINKLOCAL=/s|.*|IP6_LINKLOCAL=\"$IP6_LINKLOCAL\"|" $DGNT_SETTINGS_FILE
        else
            IP6_LINKLOCAL=""
            sed -i -e "/^IP6_LINKLOCAL=/s|.*|IP6_LINKLOCAL=\"\"|" $DGNT_SETTINGS_FILE
        fi

        # update IP6 ULA address and save to settings file
        IP6_ULA_QUERY=$(ip -6 addr show | grep -E 'inet6 fd[0-9a-f]{2}:' | awk '{print $2}' | cut -d/ -f1 | head -n 1)
        if [ "$IP6_ULA_QUERY" != "" ]; then
            IP6_ULA=$IP6_ULA_QUERY
            sed -i -e "/^IP6_ULA=/s|.*|IP6_ULA=\"$IP6_ULA\"|" $DGNT_SETTINGS_FILE
        else
            IP6_ULA=""
            sed -i -e "/^IP6_ULA=/s|.*|IP6_ULA=\"\"|" $DGNT_SETTINGS_FILE
        fi

        # update IP6 GUA address and save to settings file
        IP6_GUA_QUERY=$(ip -6 addr show scope global | grep -Eo 'inet6 ([a-f0-9:]+)' | awk '{print $2}' | head -n 1)
        if [ "$IP6_GUA_QUERY" != "" ]; then
            IP6_GUA=$IP6_GUA_QUERY
            sed -i -e "/^IP6_GUA=/s|.*|IP6_GUA=\"$IP6_GUA\"|" $DGNT_SETTINGS_FILE
        else
            IP6_GUA=""
            sed -i -e "/^IP6_GUA=/s|.*|IP6_GUA=\"\"|" $DGNT_SETTINGS_FILE
        fi

    fi


    # Check if the DigiNode has gone offline
    wget -q --connect-timeout=0.5 --spider http://google.com
    if [ $? -ne 0 ]; then
        IP4_EXTERNAL="OFFLINE"
        sed -i -e "/^IP4_EXTERNAL=/s|.*|IP4_EXTERNAL=\"OFFLINE\"|" $DGNT_SETTINGS_FILE
    fi


    # Update diginode.settings with when Dashboard last ran
    DGNT_MONITOR_LAST_RUN=$(date)
    sed -i -e "/^DGNT_MONITOR_LAST_RUN=/s|.*|DGNT_MONITOR_LAST_RUN=\"$(date)\"|" $DGNT_SETTINGS_FILE

    SAVED_TIME_1MIN="$(date +%s)"
    sed -i -e "/^SAVED_TIME_1MIN=/s|.*|SAVED_TIME_1MIN=\"$(date +%s)\"|" $DGNT_SETTINGS_FILE

fi

# ------------------------------------------------------------------------------
#    Run once every 15 minutes
#    Update the Internal & External IP
# ------------------------------------------------------------------------------

TIME_DIF_15MIN=$(($TIME_NOW_UNIX-$SAVED_TIME_15MIN))

if [ $TIME_DIF_15MIN -ge 900 ] && [ "$dgb_hold" != "YES" ] && [ "$dgb2_hold" != "YES" ]; then # (waits while a node is being held)

    if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Updating Status: 15 Minute Loop...\\n" "${INFO}"
    fi

    # update external IP, unless it is offline
    if [ "$IP4_EXTERNAL" != "OFFLINE" ]; then

        IP4_EXTERNAL_QUERY=$(dig @resolver4.opendns.com myip.opendns.com +short +timeout=5 2>/dev/null)
        if [ "$IP4_EXTERNAL_QUERY" != "" ]; then
            IP4_EXTERNAL=$IP4_EXTERNAL_QUERY
            sed -i -e "/^IP4_EXTERNAL=/s|.*|IP4_EXTERNAL=\"$IP4_EXTERNAL\"|" $DGNT_SETTINGS_FILE
        else
            IP4_EXTERNAL=""
            sed -i -e "/^IP4_EXTERNAL=/s|.*|IP4_EXTERNAL=\"\"|" $DGNT_SETTINGS_FILE
        fi

        IP6_EXTERNAL_QUERY=$(curl -6 --max-time 4 -sfL icanhazip.com)
        if [ "$IP6_EXTERNAL_QUERY" != "" ]; then
            IP6_EXTERNAL=$IP6_EXTERNAL_QUERY
            sed -i -e "/^IP6_EXTERNAL=/s|.*|IP6_EXTERNAL=\"$IP6_EXTERNAL\"|" $DGNT_SETTINGS_FILE
        else
            IP6_EXTERNAL=""
            sed -i -e "/^IP6_EXTERNAL=/s|.*|IP6_EXTERNAL=\"\"|" $DGNT_SETTINGS_FILE
        fi

        # If we get neither IPv4 or IPv6 for the external device, assume we are offline
        if [ "$IP4_EXTERNAL" = "" ] && [ "$IP6_EXTERNAL" = "" ]; then
            IP4_EXTERNAL="OFFLINE"
            sed -i -e "/^IP4_EXTERNAL=/s|.*|IP4_EXTERNAL=\"OFFLINE\"|" $DGNT_SETTINGS_FILE
            IP6_EXTERNAL="OFFLINE"
            sed -i -e "/^IP6_EXTERNAL=/s|.*|IP6_EXTERNAL=\"OFFLINE\"|" $DGNT_SETTINGS_FILE
        fi


        IP6_ULA_QUERY=$(ip -6 addr show | grep -E 'inet6 fd[0-9a-f]{2}:' | awk '{print $2}' | cut -d/ -f1 | head -n 1)
        if [ "$IP6_ULA_QUERY" != "" ]; then
            IP6_ULA=$IP6_ULA_QUERY
            sed -i -e "/^IP6_ULA=/s|.*|IP6_ULA=\"$IP6_ULA\"|" $DGNT_SETTINGS_FILE
        else
            IP6_ULA=""
            sed -i -e "/^IP6_ULA=/s|.*|IP6_ULA=\"\"|" $DGNT_SETTINGS_FILE
        fi

        IP6_GUA_QUERY=$(ip -6 addr show scope global | grep -Eo 'inet6 ([a-f0-9:]+)' | awk '{print $2}' | head -n 1)
        if [ "$IP6_GUA_QUERY" != "" ]; then
            IP6_GUA=$IP6_GUA_QUERY
            sed -i -e "/^IP6_GUA=/s|.*|IP6_GUA=\"$IP6_GUA\"|" $DGNT_SETTINGS_FILE
        else
            IP6_GUA=""
            sed -i -e "/^IP6_GUA=/s|.*|IP6_GUA=\"\"|" $DGNT_SETTINGS_FILE
        fi

    fi

    # If DigiAssets server is running, lookup local version number of DigiAssets server IP
    if [ "$DGA_STATUS" = "running" ]; then

      # Next let's try and get the minor version, which may or may not be available yet
      # If DigiAsset Node is running we can get it directly from the web server

      DGA_VER_MNR_LOCAL_QUERY=$(curl --max-time 4 localhost:8090/api/version/list.json 2>/dev/null | jq .current | sed 's/"//g')
      if [ "$DGA_VER_MNR_LOCAL_QUERY" = "NA" ]; then
          # This is a beta so the minor version doesn't exist
          DGA_VER_MNR_LOCAL="beta"
          sed -i -e "/^DGA_VER_MNR_LOCAL=/s|.*|DGA_VER_MNR_LOCAL=\"$DGA_VER_MNR_LOCAL\"|" $DGNT_SETTINGS_FILE
      elif [ "$DGA_VER_MNR_LOCAL_QUERY" != "" ]; then
          DGA_VER_MNR_LOCAL=$DGA_VER_MNR_LOCAL_QUERY
          sed -i -e "/^DGA_VER_MNR_LOCAL=/s|.*|DGA_VER_MNR_LOCAL=\"$DGA_VER_MNR_LOCAL\"|" $DGNT_SETTINGS_FILE
      else
          DGA_VER_MNR_LOCAL=""
          sed -i -e "/^DGA_VER_MNR_LOCAL=/s|.*|DGA_VER_MNR_LOCAL=|" $DGNT_SETTINGS_FILE
      fi

      # Now we can update the main DGA_VER_LOCAL variable with the current version (major or minor depending on what was found)
      if [ "$DGA_VER_MNR_LOCAL" = "beta" ]; then
          DGA_VER_LOCAL="$DGA_VER_MJR_LOCAL beta"  # e.g. DigiAsset Node v3 beta
          sed -i -e "/^DGA_VER_LOCAL=/s|.*|DGA_VER_LOCAL=\"$DGA_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
      elif [ "$DGA_VER_MNR_LOCAL" = "" ]; then
          DGA_VER_LOCAL="$DGA_VER_MJR_LOCAL"       # e.g. DigiAsset Node v3
          sed -i -e "/^DGA_VER_LOCAL=/s|.*|DGA_VER_LOCAL=\"$DGA_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
      elif [ "$DGA_VER_MNR_LOCAL" != "" ]; then
          DGA_VER_LOCAL="$DGA_VER_MNR_LOCAL"       # e.g. DigiAsset Node v3.2
          sed -i -e "/^DGA_VER_LOCAL=/s|.*|DGA_VER_LOCAL=\"$DGA_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
      fi

      # Get the local version number of NodeJS (this will also tell us if it is installed)
      NODEJS_VER_LOCAL=$(nodejs --version 2>/dev/null | sed 's/v//g')
      # Later versions use purely the 'node --version' command, (rather than nodejs)
      if [ "$NODEJS_VER_LOCAL" = "" ]; then
          NODEJS_VER_LOCAL=$(node -v 2>/dev/null | sed 's/v//g')
      fi
      sed -i -e "/^NODEJS_VER_LOCAL=/s|.*|NODEJS_VER_LOCAL=\"$NODEJS_VER_LOCAL\"|" $DGNT_SETTINGS_FILE


      IPFS_VER_LOCAL=$(ipfs --version 2>/dev/null | cut -d' ' -f3)
      sed -i -e "/^IPFS_VER_LOCAL=/s|.*|IPFS_VER_LOCAL=\"$IPFS_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
    fi


    # Lookup DigiNode Tools local version and branch
    get_dgnt_local_version

    # When the user quits, enable showing a donation plea (this ensures it is not shown more than once every 15 mins)
    DONATION_PLEA=YES
    sed -i -e "/^DONATION_PLEA=/s|.*|DONATION_PLEA=$DONATION_PLEA|" $DGNT_SETTINGS_FILE

    SAVED_TIME_15MIN="$(date +%s)"
    sed -i -e "/^SAVED_TIME_15MIN=/s|.*|SAVED_TIME_15MIN=\"$(date +%s)\"|" $DGNT_SETTINGS_FILE
fi

# ------------------------------------------------------------------------------
#    Run once every hour (and when the Dashboard starts)
#    Check for new version of DigiNode Tools
# ------------------------------------------------------------------------------

# The time of the last check is saved in diginode.settings, so reopening the Dashboard doesn't check more than once an hour.
# This uses the GitHub releases page rather than the API, so it isn't affected by the API's hourly limit.
# Skipped while offline (each attempt can take up to 20 seconds to time out), then runs once the 15 minute loop finds the Internet again.
TIME_DIF_DGNT_CHECK=$(( TIME_NOW_UNIX - ${SAVED_TIME_DGNT_CHECK:-0} ))

if [ $TIME_DIF_DGNT_CHECK -ge 3600 ] && [ "$IP4_EXTERNAL" != "OFFLINE" ]; then

    if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Checking for DigiNode Tools update...\\n" "${INFO}"
    fi

    # Check for new release of DigiNode Tools on Github (or the Sponsors Preview, if this DigiNode is on it)
    dgnt_ver_release_query=$(get_dgnt_channel_version)
    if [ "$dgnt_ver_release_query" != "" ]; then
        DGNT_VER_RELEASE=$dgnt_ver_release_query
        sed -i -e "/^DGNT_VER_RELEASE=/s|.*|DGNT_VER_RELEASE=\"$DGNT_VER_RELEASE\"|" $DGNT_SETTINGS_FILE
        # Check if there is an update for DigiNode Tools
        if [ $(version $DGNT_VER_LOCAL) -ge $(version $DGNT_VER_RELEASE) ]; then
          DGNT_UPDATE_AVAILABLE="no"
        else
          DGNT_UPDATE_AVAILABLE="yes"
        fi
    fi

    # What the Sponsors Preview brings, for the "Coming on ..." line when quitting (only shown to DigiNodes not on it)
    if [ "$SPONSOR_PREVIEW" != "YES" ]; then
        dgnt_check_preview_coming
    fi

    # reset 1 hour timer (also if the check failed, e.g. no Internet, so it isn't retried every second)
    SAVED_TIME_DGNT_CHECK=$TIME_NOW_UNIX
    if grep -q "^SAVED_TIME_DGNT_CHECK=" $DGNT_SETTINGS_FILE; then
        sed -i -e "/^SAVED_TIME_DGNT_CHECK=/s|.*|SAVED_TIME_DGNT_CHECK=\"$SAVED_TIME_DGNT_CHECK\"|" $DGNT_SETTINGS_FILE
    else
        echo "SAVED_TIME_DGNT_CHECK=\"$SAVED_TIME_DGNT_CHECK\"" >> $DGNT_SETTINGS_FILE
    fi
fi

# Check for a newer version of the operating system straight away if it hasn't been checked for this version of it
# yet (a new install, the first run after updating DigiNode Tools, or after the OS was upgraded); then once a day, below
if [ "$OS_NEW_VERSION_FOR" != "$OS_VERSION_ID" ] && [ "$IP4_EXTERNAL" != "OFFLINE" ]; then
    if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Checking for a new version of the operating system...\\n" "${INFO}"
    fi
    check_os_new_version
fi

# ------------------------------------------------------------------------------
#    Run once every 24 hours
#    Check for new version of DigiByte Core
# ------------------------------------------------------------------------------

TIME_DIF_1DAY=$(($TIME_NOW_UNIX-$SAVED_TIME_1DAY))

if [ $TIME_DIF_1DAY -ge 86400 ]; then

    if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Updating Status: 24 Hour Loop...\\n" "${INFO}"
    fi

    # items to repeat every 24 hours go here

    # check for system updates
  #  SYSTEM_SECURITY_UPDATES=$(/usr/lib/update-notifier/apt-check 2>&1 | cut -d ';' -f 1)
  #  SYSTEM_REGULAR_UPDATES=$(/usr/lib/update-notifier/apt-check 2>&1 | cut -d ';' -f 2)
  #  sed -i -e "/^SYSTEM_SECURITY_UPDATES=/s|.*|SYSTEM_SECURITY_UPDATES=\"$SYSTEM_SECURITY_UPDATES\"|" $DGNT_SETTINGS_FILE
  #  sed -i -e "/^SYSTEM_REGULAR_UPDATES=/s|.*|SYSTEM_REGULAR_UPDATES=\"$SYSTEM_REGULAR_UPDATES\"|" $DGNT_SETTINGS_FILE

    if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Checking for DigiByte Core update...\\n" "${INFO}"
    fi

    # Check for a new DigiByte Core release. This also runs when an update is already available, in case a newer
    # version has since been verified for this DigiNode.
    if [ "$DGB_STATUS" = "running" ] || [ "$DGB2_STATUS" = "running" ]; then

        # Get current software version, and write to diginode.settings (unless pre-release)
        if [ "$DGB_PRERELEASE" = "NO" ]; then
            if [ "$DGB_STATUS" = "running" ]; then
                DGB_VER_LOCAL=$(dgb_cli getnetworkinfo 2>/dev/null | grep subversion | cut -d ':' -f3 | cut -d '/' -f1)
            else
                DGB_VER_LOCAL=$(dgb_cli -testnet getnetworkinfo 2>/dev/null | grep subversion | cut -d ':' -f3 | cut -d '/' -f1)
            fi
            sed -i -e "/^DGB_VER_LOCAL=/s|.*|DGB_VER_LOCAL=\"$DGB_VER_LOCAL\"|" $DGNT_SETTINGS_FILE
        fi

        # Check for an update to DigiBye Core
        check_digibyte_update

    fi

    if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Checking for NodeJS update...\\n" "${INFO}"
    fi

    # Check for the latest release of NodeJS
    NODEJS_VER_RELEASE_QUERY=$(apt-cache policy nodejs | grep Candidate | cut -d' ' -f4 | cut -d'-' -f1)
    if [ "$NODEJS_VER_RELEASE_QUERY" != "" ]; then
      NODEJS_VER_RELEASE=$NODEJS_VER_RELEASE_QUERY
      sed -i -e "/^NODEJS_VER_RELEASE=/s|.*|NODEJS_VER_RELEASE=\"$NODEJS_VER_RELEASE\"|" $DGNT_SETTINGS_FILE
    fi

    # If there is actually a local version of NodeJS, check for an update
    if [ "$NODEJS_VER_LOCAL" != "" ]; then
        # Check if there is an update for NodeJS
        if [ $(version $NODEJS_VER_LOCAL) -ge $(version $NODEJS_VER_RELEASE) ]; then
          NODEJS_UPDATE_AVAILABLE="no"
        else
          NODEJS_UPDATE_AVAILABLE="yes"
        fi
    fi

    if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Checking for DigiAsset Node update...\\n" "${INFO}"
    fi

    # Check for new release of DigiAsset Node
    DGA_VER_RELEASE_QUERY=""
    # DGA_VER_RELEASE_QUERY=$(curl --max-time 4 -sfL https://versions.digiassetx.com/digiasset_node/versions.json 2>/dev/null | jq last | sed 's/"//g')     // disable release query as it is offline. value set to null in the line above - banana

    if [ "$DGA_VER_RELEASE_QUERY" != "" ]; then
      DGA_VER_RELEASE=$DGA_VER_RELEASE_QUERY
      DGA_VER_MJR_RELEASE=$(echo $DGA_VER_RELEASE | cut -d'.' -f1)
      sed -i -e "/^DGA_VER_RELEASE=/s|.*|DGA_VER_RELEASE=\"$DGA_VER_RELEASE\"|" $DGNT_SETTINGS_FILE
      sed -i -e "/^DGA_VER_MJR_RELEASE=/s|.*|DGA_VER_MJR_RELEASE=\"$DGA_VER_MJR_RELEASE\"|" $DGNT_SETTINGS_FILE
    fi

    # If installed, get the major release directly from the api.js file
    if test -f $DGA_INSTALL_LOCATION/lib/api.js; then
      DGA_VER_MJR_LOCAL_QUERY=$(cat $DGA_INSTALL_LOCATION/lib/api.js | grep "const apiVersion=" | cut -d'=' -f2 | cut -d';' -f1)
      if [ $DGA_VER_MJR_LOCAL_QUERY != "" ]; then
        DGA_VER_MJR_LOCAL=$DGA_VER_MJR_LOCAL_QUERY
        sed -i -e "/^DGA_VER_MJR_LOCAL=/s|.*|DGA_VER_MJR_LOCAL=\"$DGA_VER_MJR_LOCAL\"|" $DGNT_SETTINGS_FILE
      fi
    fi

    if [ "$DGA_VER_RELEASE" != "" ]; then
        sed -i -e "/^DGA_VER_RELEASE=/s|.*|DGA_VER_RELEASE=\"$DGA_VER_RELEASE\"|" $DGNT_SETTINGS_FILE

        # If there is actually a local version, then check for an update
        if [ "$DGA_VER_MJR_LOCAL" != "" ]; then

          # Check if there is an update for DigiAsset Node
          if [ $(version $DGA_VER_MJR_LOCAL) -ge $(version $DGA_VER_MJR_RELEASE) ]; then
            DGA_UPDATE_AVAILABLE="no"
          else
            DGA_UPDATE_AVAILABLE="yes"
          fi
      fi
    fi

    # Check for new release of Kubo (only if it is installed - this uses the GitHub API, which allows 60 requests an hour per IP address)
    if [ "$IPFS_VER_LOCAL" != "" ]; then

        if [ "$STARTUP_LOOP" = true ]; then
        printf "%b Checking for Kubo update...\\n" "${INFO}"
        fi

        IPFS_VER_RELEASE_QUERY=$(curl --max-time 4 -sfL https://api.github.com/repos/ipfs/kubo/releases/latest | jq -r ".tag_name" | sed 's/v//g')
        if [ "$IPFS_VER_RELEASE_QUERY" != "" ]; then
            IPFS_VER_RELEASE=$IPFS_VER_RELEASE_QUERY
            sed -i -e "/^IPFS_VER_RELEASE=/s|.*|IPFS_VER_RELEASE=\"$IPFS_VER_RELEASE\"|" $DGNT_SETTINGS_FILE

            # Check if there is an update for Go-IPFS
            if [ $(version $IPFS_VER_LOCAL) -ge $(version $IPFS_VER_RELEASE) ]; then
              IPFS_UPDATE_AVAILABLE="no"
            else
              IPFS_UPDATE_AVAILABLE="yes"
            fi
        fi
    fi



    # Is there a newer version of the operating system? (shown on the OS row)
    if [ "$IP4_EXTERNAL" != "OFFLINE" ]; then
        if [ "$STARTUP_LOOP" = true ]; then
        printf "%b Checking for a new version of the operating system...\\n" "${INFO}"
        fi
        check_os_new_version
    fi

    # reset 24 hour timer
    SAVED_TIME_1DAY="$(date +%s)"
    sed -i -e "/^SAVED_TIME_1DAY=/s|.*|SAVED_TIME_1DAY=\"$(date +%s)\"|" $DGNT_SETTINGS_FILE
fi

if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Generating dashboard...\\n" "${INFO}"
fi


###################################################################
#### GENERATE DISPLAY OUTPUT ######################################
###################################################################

# Store the previous terminal width (in case it has been resized since the previous loop)
term_width_previous=$term_width

# Get the width of the terminal
term_width=$(tput cols)

# Has the table been rezized since previous loop?
if [ "$term_width" != "$term_width_previous" ]; then
    terminal_resized="yes"
else
    terminal_resized="no"
fi

###################################################################
# DISPLAY REGENERATING SCREEN WHEN THE TERMINAL WIDTH HAS CHANGED #
###################################################################

if [ "$terminal_resized" = "yes" ] && [ "$STARTUP_LOOP" = false ]; then

    # Define the strings with line breaks
    string1="               Tip: To open a website URL, hold\n                    Ctrl (Win) or Cmd (Mac) when clicking it."
    string2="                  Tip: To resize the dashboard, press\n                       Ctrl +/- (Win) or Cmd +/- (Mac)."

    # Create an array from the individual strings
    strings=("$string1" "$string2")

    # Get the current time
#    current_time=$(date +%s)

    # Check if 60 seconds have passed since the last selection
#    if ((current_time - last_tip_selection_time >= 500)) || [ "$change_tip" = "yes" ]; then
    if [ "$change_tip" = "yes" ]; then

        # Use shuf to generate a random index
        random_index=$(shuf -i 0-1 -n 1)

        # Use the random index to select a random string from the array
        random_tip="${strings[random_index]}"

        # Update the last tip selection time
 #       last_tip_selection_time=$current_time   

        change_tip="no"
    else

        # Display the random string
        printf "$random_tip"

    fi

    # Gernerate out to display when regenerating dashboard after the terminal is resized
    output_regenerating=$(printf '\e[2J\e[H';

    #echo -e "${txtbld}"
    echo -e "${txtbld}        ____   _         _   _   __            __     "             
    echo -e "       / __ \ (_)____ _ (_) / | / /____   ____/ /___   "
    echo -e "      / / / // // __ '// / /  |/ // __ \ / __  // _ \  ${txtrst}┳┓   ┓ ┓        ┓${txtbld}"
    echo -e "     / /_/ // // /_/ // / / /|  // /_/ // /_/ //  __/  ${txtrst}┃┃┏┓┏┣┓┣┓┏┓┏┓┏┓┏┫${txtbld}"
    echo -e "    /_____//_/ \__, //_/ /_/ |_/ \____/ \__,_/ \___/   ${txtrst}┻┛┗┻┛┛┗┗┛┗┛┗┻┛ ┗┻${txtbld}"
    echo -e "               /____/                                  ${txtrst}"                    
    #echo ""  
    echo ""
    echo ""
    echo ""
    echo "               ╔═══════════════════════════════════════════╗ "
    echo "               ║                                           ║"
    echo "               ║   ${txtbld}Regenerating dashboard. Please wait...${txtrst}  ║"
    echo "               ║                                           ║"
    echo "               ╚═══════════════════════════════════════════╝"
    echo ""
    echo ""
    echo ""
    echo ""
    echo ""

    # Display the random tip
    printf "$random_tip"

    )

    echo "$output_regenerating"
fi

#####################################
### GENERATE DIGINODE DASHBOARD #####
#####################################

# Calculate column widths based on terminal width
col1_width=16
col2_width=16
col3_width=$((term_width - col1_width - col2_width - 6))  # 13 is for padding and borders
col4_width=10

generate_table_border() {
    # Using printf's repetition functionality to fill space or other characters

    local col1_content col2_content col3_content

    # Determine content for column 1
    if [ "$2" = "═" ]; then
        col1_content=$(printf "%0.s═" $(seq 1 $col1_width))
    else
        col1_content=$(printf "%-*s" $col1_width "$2")
    fi

    # Determine content for column 2
    if [ "$4" = "═" ]; then
        col2_content=$(printf "%0.s═" $(seq 1 $col2_width))
    else
        col2_content=$(printf "%-*s" $col2_width "$4")
    fi

    # Determine content for column 3
    col3_content=$(printf "%0.s$6" $(seq 1 $col3_width))

    # Construct the full row, with a leading space, and print it
    printf " %s%s%s%s%s%s%s\n" "$1" "$col1_content" "$3" "$col2_content" "$5" "$col3_content" "$7"
}


# Recalculate the Dashboard layout if the width of the terminal has changed
if [ "$terminal_resized" = "yes" ] || [ "$STARTUP_LOOP" = true ]; then

    # Generate table border rows
    sm_row_01=$(generate_table_border "╔" "═" "╦" "═" "╦" "═" "╗")
    sm_row_02_mainnet=$(generate_table_border "║" " (MAINNET)" "╠" "═" "╬" "═" "╣")
    sm_row_02_testnet=$(generate_table_border "║" " (TESTNET)" "╠" "═" "╬" "═" "╣")
    sm_row_02_regtest=$(generate_table_border "║" " (REGTEST)" "╠" "═" "╬" "═" "╣")
    sm_row_02_signet=$(generate_table_border "║" " (SIGNET)" "╠" "═" "╬" "═" "╣")
    sm_row_03=$(generate_table_border "╠" "═" "╬" "═" "╬" "═" "╣")
    sm_row_04=$(generate_table_border "║" " " "╠" "═" "╬" "═" "╣")
    sm_row_05=$(generate_table_border "╚" "═" "╩" "═" "╩" "═" "╝")
    sm_row_06=$(generate_table_border "╔" "═" "╦" "═" "═" "═" "╗")
    sm_row_07=$(generate_table_border "║" "═" "╬" "═" "═" "═" "╣")
    sm_row_08=$(generate_table_border "╚" "═" "╩" "═" "═" "═" "╝")
    sm_row_digifact_topbar=$(generate_table_border "╔" "═" "═" "═" "═" "═" "╗")
    sm_row_digifact_middle=$(generate_table_border "╠" "═" "═" "═" "═" "═" "╣")
    sm_row_digifact_bottom=$(generate_table_border "╚" "═" "═" "═" "═" "═" "╝")

    # Calculate the column widths based on terminal width
    col_width_dgb_connections_low=$((term_width - 38 - 29 - 3 - 2)) 
    col_width_dgb_connections_max=$((term_width - 38 - 13 - 3 - 2))
    col_width_dgb_blockheight_long=$((term_width - 39 - 32 - 3 - 2)) 
    col_width_dgb_blockheight=$((term_width - 38 - 19 - 3 - 2)) 
    col_width_dgb_mempool=$((term_width - 38 - 30 - 3 - 2)) 
    col_width_dgb_uptime=$((term_width - 38 - 3 - 1)) 
    col_width_dgb_uptime_long=$((term_width - 38 - 39 - 3 - 2)) 
    col_width_dgb_ports=$((term_width - 38 - 3 - 1)) 
    col_width_dgb_ports_long=$((term_width - 37 - 16 - 3 - 3)) 
    col_width_dgb_ports_longer=$((term_width - 37 - 24 - 3 - 3)) 
    col_width_dgb_wallet_balance=$((term_width - 38 - 3 - 1)) 
    col_width_dgb_status=$((term_width - 38 - 3 - 1 + 11)) 
    col_width_dgb_status_nocolor=$((term_width - 38 - 3 - 1)) 
    col_width_dgb_startingup=$((term_width - 38 - 14 - 3 - 2 + 11)) 
    col_width_dga_status=$((term_width - 38 - 3 - 1 + 8)) 

    col_width_software_wide=$((term_width - 21 - 50 - 2)) 
    col_width_software=$((term_width - 21 - 35 - 3 + 4)) 
    col_width_software_narrow=$((term_width - 21 - 27 - 3 - 2 + 8)) 
    col_width_software_noupdate=$((term_width - 21 - 3 - 1)) 

    col_width_software_dgnt_wide=$((term_width - 21 - 50 + 1)) 

    col_width_software_dgbpr_wide=$((term_width - 21 - 50 - 3 + 1)) 
    col_width_software_dgbpr=$((term_width - 21 - 37 - 3 + 2)) 
    col_width_software_dgbpr_lessnarrow=$((term_width - 21 - 35 - 3 + 9))
    col_width_software_dgbpr_narrow=$((term_width - 21 - 27 - 3 + 2)) 

    col_width_software_dgb_wide=$((term_width - 21 - 50 - 2)) 
    col_width_software_dgb=$((term_width - 21 - 37 - 3 + 2)) 
    col_width_software_dgb_narrow=$((term_width - 21 - 27 - 3 + 2)) 

    col_width_software_kubo_wide=$((term_width - 21 - 50 + 6)) 
    col_width_software_kobo=$((term_width - 21 - 35 - 3 + 4)) 
    col_width_software_kubo_narrow=$((term_width - 21 - 27 - 3 - 2 + 8)) 

    col_width_software_node_wide=$((term_width - 21 - 50 + 6)) 
    col_width_software_node=$((term_width - 21 - 42 - 3 + 9)) 
    col_width_software_node_narrow=$((term_width - 21 - 35 - 3 + 9)) 

    col_width_software_dga_wide=$((term_width - 21 - 50 + 4)) 
    col_width_software_dga=$((term_width - 21 - 35 - 3 + 7)) 
    col_width_software_dga_narrow=$((term_width - 21 - 27 - 3 + 9)) 

    col_width_sys_ip4_bothoffline=$((term_width - 17 - 3)) 
    col_width_sys_ip4_oneoffline=$((term_width - 17 - 3)) 

    generate_digifact_box="yes"
    generate_dgb_lowcon_msg="yes"
    if [ "$DGB_DUAL_NODE" = "YES" ]; then
        generate_dgb2_lowcon_msg="yes"
    fi
    generate_quit_message="yes"
    generate_quit_message_with_porttest="yes"
fi



### GENERATE DIGINODE DASHBOARD - TABLE ROWS #####

right_border="  ║ "
right_border_width=${#right_border} 

# Three/two column row (first two narrow columns are one static string, main content is 3rd.)
# Print the long text if it fits in column three (after <used> characters already in it), else the short one.
# Usage: pi_fit_col3 "<col 1+2 text>" <used> "<long text>" "<short text>"
pi_fit_col3() {
    local available=$(( term_width - ${#1} - right_border_width - $2 ))
    if [ "${#3}" -le "$available" ]; then
        printf "%s" "$3"
    else
        printf "%s" "$4"
    fi
}

# How many characters a piece of Dashboard text takes up on screen, in REPLY: its length once escapes like \e[91m are
# turned into colours, and the colour codes left out. Done in bash itself - the Dashboard draws every row every second,
# and starting echo and sed for each column made each refresh about 0.4 seconds slower on a Raspberry Pi.
#
# Usage: dgnt_visible_length "<text>"
dgnt_visible_length() {
    local text
    printf -v text '%b' "$1"
    while [[ $text =~ ^(.*)$'\e'\[[0-9\;]*m(.*)$ ]]; do
        text="${BASH_REMATCH[1]}${BASH_REMATCH[2]}"
    done
    REPLY=${#text}
}

# A usage bar for the DISK / MEMORY / SWAP / CPU USAGE rows, in REPLY: 10, 20, 25 or 40 blocks (one for each 10%, 5%,
# 4% or 2.5%, rounded to the nearest), filling from the left - used in white (red at 80% or more), free in dim grey. Empty if
# the % isn't known.
#
# Usage: usage_bar <percent> [length: 10 (default), 20, 25 or 40]
usage_bar() {
    REPLY=""
    [[ "$1" =~ ^[0-9]+$ ]] || return
    local length=${2:-10}
    local used=$(( ($1 * length + 50) / 100 ))
    [ "$used" -gt "$length" ] && used=$length
    local colour="$dbcol_bwht"
    [ "$1" -ge 80 ] && colour="$dbcol_bred"
    local bar="■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■"
    REPLY="${colour}${bar:0:used}${dbcol_rst}\e[90m${bar:0:$(( length - used ))}${dbcol_rst}"
}

# A temperature bar for the TEMPERATURE row (Raspberry Pi only), in REPLY: how close the Pi is to 80 °C, where it
# slows itself down (Raspberry Pi 4 and 5) - a full bar is 80 °C (10, 20, 25 or 40 blocks, like the usage bars). White
# normally, yellow from 70 °C, red at 80 °C or more. Empty if the temperature isn't known.
#
# Usage: temperature_bar <°C> [length: 10 (default), 20, 25 or 40]
temperature_bar() {
    REPLY=""
    [[ "$1" =~ ^-?[0-9]+$ ]] || return
    local length=${2:-10}
    local used=$(( ($1 * length + 40) / 80 ))
    [ "$used" -lt 0 ] && used=0
    [ "$used" -gt "$length" ] && used=$length
    local colour="$dbcol_bwht"
    [ "$1" -ge 70 ] && colour="$dbcol_bylw"
    [ "$1" -ge 80 ] && colour="$dbcol_bred"
    local bar="■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■"
    REPLY="${colour}${bar:0:used}${dbcol_rst}\e[90m${bar:0:$(( length - used ))}${dbcol_rst}"
}

# A row with a progress bar, for the node's progress rows (SYNC HEADERS, SYNC BLOCKS, WALLET RESCAN, BUILD INDEX):
# the bar (rounded down, so it is never full early), the percentage, and some text on the right. Each right-hand text
# is tried in turn (fullest first) with the longest bar that fits - 50 blocks (one per 2%), 40 (2.5%), 25 (4%) or 20
# (5%) - so the text gets shorter before the bar does; then with 10 blocks (10%). Texts can be grouped with "--": a
# group is tried in full (down to 10 blocks) before the next, e.g. so the time left is kept before a longer bar is.
# If nothing fits, no bar.
#
# Usage: dgnt_bar_row <label (up to 14 characters)> <progress in hundredths of a % (45.23% = 4523)> <fill colour>
#                     <right-hand text> [shorter right-hand text...] [-- <next group of texts>...]
dgnt_bar_row() {
    local label=$1 hundredths=$2 fill_colour=$3
    shift 3
    [ "$hundredths" -lt 0 ] && hundredths=0
    [ "$hundredths" -gt 10000 ] && hundredths=10000
    local leftcol perc
    printf -v leftcol ' ║                ║ %14s ║  ' "$label"
    printf -v perc '%d.%02d' $(( hundredths / 100 )) $(( hundredths % 100 ))
    # The texts can come in groups separated by "--" (e.g. texts with the time left, then without): each group is tried
    # in full - with 50 to 20 blocks, then with 10 - before the next group
    local tries=() len right group=() last=""
    dgnt_bar_add_group() {
        local r l
        for r in "${group[@]}"; do for l in 50 40 25 20; do tries+=("$l|$r"); done; done
        for r in "${group[@]}"; do tries+=("10|$r"); done
        group=()
    }
    for right in "$@"; do
        if [ "$right" = "--" ]; then dgnt_bar_add_group; else group+=("$right"); last=$right; fi
    done
    dgnt_bar_add_group
    tries+=("0|$last")
    local bar="■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■" try try3 len3 len4 used blocks
    for try in "${tries[@]}"; do
        blocks=${try%%|*}; right=${try#*|}
        used=$(( hundredths * blocks / 10000 ))
        if [ "$blocks" -gt 0 ]; then
            try3="${fill_colour}${bar:0:used}${dbcol_rst}\e[90m${bar:0:$(( blocks - used ))}${dbcol_rst}  ${perc} %"
        else
            try3="${perc} %"
        fi
        dgnt_visible_length "$try3"; len3=$REPLY
        dgnt_visible_length "[ $right ]"; len4=$REPLY
        if [ $(( term_width - ${#leftcol} - right_border_width - len3 - len4 )) -ge 1 ] || [ "$blocks" -eq 0 ]; then
            db_content_c1_c2_c3f_c4 "$leftcol" "$try3" "$right"
            return 0
        fi
    done
}

# A count in short form, in REPLY: 16,039,998 -> 16.0M, 260,000 -> 260K, 950 -> 950. Rounded down, or to the nearest
# if the second argument is "nearest" (so "16.0M of 24.7M" can never show the same number twice before it finishes).
#
# Usage: dgnt_short_count <number> [nearest]
dgnt_short_count() {
    local n=$1 add=0
    [[ "$n" =~ ^[0-9]+$ ]] || { REPLY=$n; return; }
    if [ "$n" -ge 1000000 ]; then
        [ "$2" = "nearest" ] && add=50000
        local tenths=$(( (n + add) / 100000 ))
        REPLY="$(( tenths / 10 )).$(( tenths % 10 ))M"
    elif [ "$n" -ge 1000 ]; then
        [ "$2" = "nearest" ] && add=500
        REPLY="$(( (n + add) / 1000 ))K"
    else
        REPLY=$n
    fi
}

# While a node is doing its initial sync, its BLOCK HEIGHT row becomes a progress row with a bar - one at a time, for
# whatever the node is mainly doing, to show that it is getting on and roughly how much is left:
#  - SYNC HEADERS while the block headers are still arriving (blocks hardly move then): headers received out of the
#    network's height (as the node's peers report it), with a light grey bar, so it looks different from the blocks.
#  - SYNC BLOCKS once the headers are in: the sync progress, with a white bar.
#  - REINDEX instead of SYNC BLOCKS if the node was started with -reindex (rebuilding from the block files on disk).
# Once synced, it is the BLOCK HEIGHT row again. Returns 1 (and shows nothing) if the node is synced.
#
# Usage: display_sync_progress_row <sync % (e.g. "45.23 ")> <sync progress ("synced" or not)> <block count> <size>
#                                  <headers> <network height> <reindexing (YES/NO)> <time left (e.g. "3 days left")>
display_sync_progress_row() {
    [ "$2" = "synced" ] && return 1
    local perc=${1%% *}
    [[ "$perc" =~ ^[0-9]+(\.[0-9]+)?$ ]] || return 1
    local whole=${perc%%.*}
    [ "$whole" -ge 100 ] && return 1
    local headers=${5:-0} network=${6:-0}
    [[ "$headers" =~ ^[0-9]+$ ]] || headers=0
    [[ "$network" =~ ^[0-9]+$ ]] || network=0

    if [ "$7" != "YES" ] && [ "$network" -gt 0 ] && [ "$headers" -lt $(( network - 100 )) ]; then
        local headers_f network_f
        printf -v headers_f "%'d" "$headers"; printf -v network_f "%'d" "$network"
        # "16,039,998 of 24,656,826" (no "Headers" - the row's label says it), then 16.0M of 24.7M on narrower windows
        local headers_s network_s
        dgnt_short_count "$headers"; headers_s=$REPLY
        dgnt_short_count "$network" nearest; network_s=$REPLY
        if [ -n "$8" ]; then
            dgnt_bar_row "SYNC HEADERS" $(( headers * 10000 / network )) "\e[37m" \
                "$headers_f of $network_f | $8" "$headers_s of $network_s | $8" -- \
                "$headers_f of $network_f" "$headers_s of $network_s"
        else
            dgnt_bar_row "SYNC HEADERS" $(( headers * 10000 / network )) "\e[37m" \
                "$headers_f of $network_f" "$headers_s of $network_s"
        fi
        return 0
    fi

    # The sync % in hundredths (45.23 -> 4523)
    local frac=${perc#*.} label="SYNC BLOCKS"
    [ "$frac" = "$perc" ] && frac=""
    frac="${frac}00"; frac=${frac:0:2}
    [ "$7" = "YES" ] && label="REINDEX"
    if [ -n "$8" ]; then
        dgnt_bar_row "$label" $(( whole * 100 + 10#$frac )) "$dbcol_bwht" \
            "$3 Blocks | Size: ${4}b | $8" "$3 Blocks | $8" -- "$3 Blocks | Size: ${4}b" "$3 Blocks"
    else
        dgnt_bar_row "$label" $(( whole * 100 + 10#$frac )) "$dbcol_bwht" \
            "$3 Blocks | Size: ${4}b" "$3 Blocks"
    fi
    return 0
}

# WALLET RESCAN row, while one of a node's wallets is being rescanned (e.g. after restoring or importing a wallet, the
# node reads the blockchain again to find its transactions, which can take a long time on a Raspberry Pi). Shown under
# the BLOCK HEIGHT row, with the divider above it. Nothing is shown if no wallet is being rescanned.
#
# Usage: display_wallet_rescan_row <progress (0 to 1, empty if none)> <wallet name> <seconds so far>
display_wallet_rescan_row() {
    [[ "$1" =~ ^[0-9]*\.?[0-9]+([eE]-?[0-9]+)?$ ]] || return 0
    local hundredths secs=${3:-0} name=${2:-default} took
    hundredths=$(awk -v p="$1" 'BEGIN { printf "%d", p * 10000 }')
    [[ "$secs" =~ ^[0-9]+$ ]] || secs=0
    if [ "$secs" -ge 3600 ]; then
        took="$(( secs / 3600 )) hr $(( secs % 3600 / 60 )) min"
    else
        took="$(( secs / 60 )) min $(( secs % 60 )) sec"
    fi
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
    dgnt_bar_row "WALLET RESCAN" "$hundredths" "$dbcol_bwht" "Wallet: $name | $took" "Wallet: $name" "$name"
}

# BUILD INDEX row, while a node that is already synced is building one of its indexes - e.g. one that was switched on
# later, such as the transaction index (during the first sync the indexes keep up with the blocks, so it isn't shown).
# Shown under the BLOCK HEIGHT row, with the divider above it.
#
# Usage: display_index_build_row <index name, empty if none> <index height> <block count>
display_index_build_row() {
    [ -n "$1" ] || return 0
    local height=${2:-0} blocks=${3//,/} name
    [[ "$height" =~ ^[0-9]+$ ]] || height=0
    [[ "$blocks" =~ ^[0-9]+$ ]] && [ "$blocks" -gt 0 ] || return 0
    case "$1" in
        txindex) name="Transaction index" ;;
        coinstatsindex) name="Coin stats index" ;;
        "basic block filter index") name="Block filter index" ;;
        digidollarstatsindex) name="DigiDollar stats index" ;;
        *) name=$1 ;;
    esac
    local height_f blocks_f
    printf -v height_f "%'d" "$height"; printf -v blocks_f "%'d" "$blocks"
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
    dgnt_bar_row "BUILD INDEX" $(( height * 10000 / blocks )) "$dbcol_bwht" \
        "$name | $height_f of $blocks_f Blocks" "$name" "${1:0:20}"
}

# Does a row have room for a usage bar of the given length (+ 2 spaces), with at least one space before its right-hand
# column (if it has one)?
#
# Usage: usage_bar_fits "<col 1+2 text>" "<col 3 text>" "<col 4 text, or empty>" [length: 10 (default), 20, 25 or 40]
usage_bar_fits() {
    local len3 len4=0 length=${4:-10}
    dgnt_visible_length "$2"; len3=$REPLY
    if [ -n "$3" ]; then dgnt_visible_length "[ $3 ]"; len4=$REPLY; fi
    [ $(( term_width - ${#1} - right_border_width - len3 - len4 - length - 2 )) -ge 1 ]
}

db_content_c1_c2_c3f() {
    local combined_col1_2_text="$1"
    local col3_text="$2"

    # Calculate width for first two columns combined e.g. " ║ DIGIBYTE NODE  ║    CONNECTIONS ║  "
    combined_col1_2_width=${#combined_col1_2_text} 

    # Calculate width available for column three content
    col3_width=$(( term_width - combined_col1_2_width - right_border_width ))  # Width of column 3 fill area

    # Length on screen, without the colour codes
    dgnt_visible_length "$col3_text"
    local col3_text_length=$REPLY

    local col3_padding=$(( col3_width - col3_text_length ))

    # Constructing the row based on the described format (printf -v: no subshells)
    local full_row part
    printf -v full_row "%-${combined_col1_2_width}s" "${combined_col1_2_text}"  # Combined Column 1 and 2 with added space (left-aligned)
    printf -v part "%b%-${col3_padding}s" "$col3_text"  # Column 3 content (left-aligned) with spacer
    full_row+=$part
    full_row+=$right_border  # The right edge border with spaces

    # Print the row without it wrapping to the next line
    printf "%s\n" "$full_row"

}

# Four/three column row (first two columns are one static string, main content is 3rd, 4th column is right-aligned inside square brackets )
db_content_c1_c2_c3f_c4() {
    local combined_col1_2_text="$1"
    local col3_text="$2"
    local col4_text="[ $3 ]"

    # Calculate width for first two columns combined
    combined_col1_2_width=${#combined_col1_2_text} 

    # Lengths on screen, without the colour codes
    dgnt_visible_length "$col3_text"
    local col3_text_length=$REPLY
    dgnt_visible_length "$col4_text"
    local col4_text_length=$REPLY

    # Calculate width available for column three and four content
    local col3_4_width=$(( term_width - combined_col1_2_width - right_border_width - col4_text_length))
    local col3_padding=$(( col3_4_width - col3_text_length ))

    # Constructing the row based on the described format (printf -v: no subshells)
    local full_row part
    printf -v full_row "%-${combined_col1_2_width}s" "${combined_col1_2_text}"  # Combined Column 1 and 2 with added space (left-aligned)
    printf -v part "%b%-${col3_padding}s" "$col3_text"  # Column 3 content (left-aligned) with spacer
    full_row+=$part
    printf -v part "%b%s" "$col4_text" "$right_border"  # Column 4 and The right edge border with spaces
    full_row+=$part

    # Print the row without it wrapping to the next line
    printf "%s\n" "$full_row"
}




# Create finite width chain variables for first column
if [ "$DGB_NETWORK_CURRENT" = "MAINNET" ]; then
    dgb_chain_firstcol="(MAINNET)     "
    dgb_chain_caps="MAINNET"
    dgb_tor_address_label="DigiByte Mainnet:"
    dgb_tor_address_label_short="Mainnet:"
    dgb_tor_address_label_shortest="MN:"
elif [ "$DGB_NETWORK_CURRENT" = "TESTNET" ]; then
    dgb_chain_firstcol="(TESTNET)     "
    dgb_chain_caps="TESTNET"
    dgb_tor_address_label="DigiByte Testnet:"
    dgb_tor_address_label_short="Testnet:"
    dgb_tor_address_label_shortest="TN:"
elif [ "$DGB_NETWORK_CURRENT" = "REGTEST" ]; then
    dgb_chain_firstcol="(REGTEST)     "
    dgb_chain_caps="REGTEST"
    dgb_tor_address_label="DigiByte Regtest:"
    dgb_tor_address_label_short="Regtest:"
    dgb_tor_address_label_shortest="RT:"
elif [ "$DGB_NETWORK_CURRENT" = "SIGNET" ]; then
    dgb_chain_firstcol="(SIGNET)      "
    dgb_chain_caps="SIGNET"
    dgb_tor_address_label="DigiByte Signet:"
    dgb_tor_address_label_short="Signet:"
    dgb_tor_address_label_shortest="SN:"
else
    dgb_chain_firstcol="              "
fi

# May sure displayed RPC port only changes when there is a new value
if [ "$RPC_PORT" != "" ]; then
    dgb_rpcport_display=$RPC_PORT
fi
if [ "$RPC2_PORT" != "" ]; then
    dgb2_rpcport_display=$RPC2_PORT
fi

# FORMAT DIGIFACT BASED ON TERMINAL WIDTH

# regenerate digifact box
if [ "$generate_digifact_box" = "yes" ] && [ "$digifact_content" != "" ]; then
    digifact_box_termwidth_title=$(format_bordered_title "$digifact_title" " ║ " " ║ " "terminal_width")
    digifact_box_termwidth_content=$(format_bordered_paragraph "$digifact_content" " ║ " " ║ " "  ║ " "terminal_width")
    generate_digifact_box="no"
fi   

# Setup function to display DigiFact dashboard
display_digifact_termwidth() {

    if [ "$digifact_content" != "" ]; then
        echo "$sm_row_digifact_topbar" # "╔" "═" "═" "═" "═" "═" "╗"
        echo "$digifact_box_termwidth_title"
        echo "$sm_row_digifact_middle" # "╠" "═" "═" "═" "═" "═" "╣"
        echo "$digifact_box_termwidth_content"
        echo "$sm_row_digifact_bottom" # "╚" "═" "═" "═" "═" "═" "╝"
    fi
} 

# FORMAT LOWCON MESSAGES BASED ON TERMINAL WIDTH

# Enable primary mainnet node port test message when connections are low
if { [ "$DGB_STATUS" = "running" ] && [ "${DGB_CONNECTIONS:-0}" -le 8 ] && [ "$DGB_NETWORK_CURRENT" = "MAINNET" ]; } && [ "$DGB_MAINNET_PORT_TEST_ENABLED" = "YES" ]; then
    if [ "$dgb_lowcon_porttest_msg" != "For more help, press P to run a Port Test." ]; then
        dgb_lowcon_porttest_msg="For more help, press P to run a Port Test."
        generate_dgb_lowcon_msg="yes"
    fi
# Enable primary node testnet port test message when connections are low
elif { [ "$DGB_STATUS" = "running" ] && [ "${DGB_CONNECTIONS:-0}" -le 8 ] && [ "$DGB_NETWORK_CURRENT" = "TESTNET" ]; } && [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "YES" ]; then
    if [ "$dgb_lowcon_porttest_msg" != "For more help, press P to run a Port Test." ]; then
        dgb_lowcon_porttest_msg="For more help, press P to run a Port Test."
        generate_dgb_lowcon_msg="yes"
    fi
else
    if [ "$dgb_lowcon_porttest_msg" != "" ]; then
        dgb_lowcon_porttest_msg=""
        generate_dgb_lowcon_msg="yes"
    fi
fi

# Enable secondary node port test message when connections are low
if { [ "$DGB2_STATUS" = "running" ] && [ "${DGB2_CONNECTIONS:-0}" -le 8 ]; } && [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "YES" ]; then
    if [ "$dgb_lowcon_porttest_msg" != "For more help, press P to run a Port Test." ]; then
        dgb2_lowcon_porttest_msg="For more help, press P to run a Port Test."
        generate_dgb2_lowcon_msg="yes"
    fi
else
    if [ "$dgb_lowcon_porttest_msg" != "" ]; then
        dgb2_lowcon_porttest_msg=""
        generate_dgb2_lowcon_msg="yes"
    fi
fi


# The port forwarding warning is only needed while the connection count is low AND no other node has connected in: an
# incoming connection shows the port is open (e.g. straight after a restart, with a few incoming connections, it isn't
# shown). With Tor on, incoming connections can come through Tor without the port being open, so then it goes on the
# connection count alone, as before.
dgb_port_warn="NO"
if [ "$DGB_STATUS" = "running" ] && [ "${DGB_CONNECTIONS:-0}" -le 8 ] && [ "$DGB_NETWORK_CURRENT" != "REGTEST" ]; then
    if [ "$DGB_TOR" = "on" ] || [ "${DGB_PEERS_IN:-0}" -eq 0 ]; then dgb_port_warn="YES"; fi
fi
dgb2_port_warn="NO"
if [ "$DGB2_STATUS" = "running" ] && [ "${DGB2_CONNECTIONS:-0}" -le 8 ]; then
    if [ "$DGB2_TOR" = "on" ] || [ "${DGB2_PEERS_IN:-0}" -eq 0 ]; then dgb2_port_warn="YES"; fi
fi

# regenerate dgb_lowcon_msg
if [ "$dgb_port_warn" = "YES" ] && [ "$generate_dgb_lowcon_msg" = "yes" ]; then
    dgb_lowcon_msg="WARNING: Your DigiByte ${DGB_NETWORK_CURRENT,,} connection count is low, and no other nodes have connected to yours yet. Have you forwarded port $DGB_LISTEN_PORT on your router? If yes, wait a few minutes. This message will disappear once another node connects to yours. $dgb_lowcon_porttest_msg"
    dgb_lowcon_msg=$(format_bordered_paragraph "$dgb_lowcon_msg" " ║                ║         STATUS ║  " " ║                ║                ║  " "  ║ " "terminal_width")
    generate_dgb_lowcon_msg="no"
fi

# Setup function to display DigiFact primary DigiByte Node low connection message
display_dgb_lowcon_msg() {
    echo "$dgb_lowcon_msg"
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
} 

# regenerate dgb2_lowcon_msg
if [ "$dgb2_port_warn" = "YES" ] && [ "$generate_dgb2_lowcon_msg" = "yes" ]; then
    dgb2_lowcon_msg="WARNING: Your DigiByte testnet connection count is low, and no other nodes have connected to yours yet. Have you forwarded port $DGB2_LISTEN_PORT on your router? If yes, wait a few minutes. This message will disappear once another node connects to yours. $dgb2_lowcon_porttest_msg"
    dgb2_lowcon_msg=$(format_bordered_paragraph "$dgb2_lowcon_msg" " ║                ║         STATUS ║  " " ║                ║                ║  " "  ║ " "terminal_width")
    generate_dgb2_lowcon_msg="no"
fi

# Setup function to display DigiFact primary DigiByte Node low connection message
display_dgb2_lowcon_msg() {
    echo "$dgb2_lowcon_msg"
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
} 


# FORMAT QUIT MESSAGE BASED ON TERMINAL WIDTH

# Function to center quit message
center_quit_message() {
    local quit_msg_text="$1"
    local sentences=()
    local sentence
    local line=""
    local line_len=0
    local sentence_len
    local stripped
    local output=""

    # Split the message into its separate instructions (each ends with ". "), so on a narrow terminal it wraps between
    # them rather than being cut off. As many instructions as will fit go on each line, and each line is centred.
    while [[ "$quit_msg_text" =~ ^(.*\.)\ (.+)$ ]]; do
        sentences=("${BASH_REMATCH[2]}" "${sentences[@]}")
        quit_msg_text="${BASH_REMATCH[1]}"
    done
    sentences=("$quit_msg_text" "${sentences[@]}")

    for sentence in "${sentences[@]}"; do
        # Strip ANSI color codes for calculation purposes
        dgnt_visible_length "$sentence"
        sentence_len=$REPLY
        if [ -n "$line" ] && [ $((line_len + 1 + sentence_len)) -gt "$term_width" ]; then
            output+="$(center_quit_line "$line" "$line_len")"$'\n'
            line=""
            line_len=0
        fi
        if [ -n "$line" ]; then
            line+=" $sentence"
            line_len=$((line_len + 1 + sentence_len))
        else
            line="$sentence"
            line_len=$sentence_len
        fi
    done
    output+="$(center_quit_line "$line" "$line_len")"

    printf "%s" "$output"
}

# Centre one line of the quit message. Usage: center_quit_line <text> <visible length>
center_quit_line() {
    local left_padding=$(( ($term_width - $2) / 2 ))
    local right_padding=$(( term_width - left_padding - $2 ))
    if [ $left_padding -lt 0 ]; then left_padding=0; fi
    if [ $right_padding -lt 0 ]; then right_padding=0; fi
    printf "%${left_padding}s"
    printf "%b" "$1"
    printf "%${right_padding}s"
}



# P (port test) is offered whenever a node is running and the external IP address is known: "test open ports" while a
# test is still due, "test ports again" once every test has passed (pressing it then tests every running node again).
port_test_offer="NO"
port_test_due="NO"
if [ "$IP4_EXTERNAL" != "OFFLINE" ] && [ "$IP4_EXTERNAL" != "" ]; then
    if [ "$DGB_STATUS" = "running" ] || { [ "$DGB_DUAL_NODE" = "YES" ] && [ "$DGB2_STATUS" = "running" ]; }; then
        port_test_offer="YES"
    fi
    if { [ "$IPFS_PORT_TEST_ENABLED" = "YES" ] && [ "$DGA_CONSOLE_QUERY" != "" ] && [ "$IPFS_PORT_NUMBER" != "" ]; } || \
       { [ "$DGB_MAINNET_PORT_TEST_ENABLED" = "YES" ] && [ "$DGB_STATUS" = "running" ] && [ "$DGB_NETWORK_CURRENT" = "MAINNET" ]; } || \
       { [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "YES" ] && [ "$DGB_STATUS" = "running" ] && [ "$DGB_NETWORK_CURRENT" = "TESTNET" ]; } || \
       { [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "YES" ] && [ "$DGB2_STATUS" = "running" ]; }; then
        port_test_offer="YES"
        port_test_due="YES"
    fi
fi
# The footer's P wording depends on whether a test is due, so rebuild it when that changes
if [ "$port_test_due" != "$port_test_due_shown" ]; then
    port_test_due_shown=$port_test_due
    generate_quit_message_with_porttest="yes"
fi

# Is there a WALLET BALANCE row to show or hide with W? (only while a synced node's wallet holds DGB)
wallet_row_available="NO"
if [ "$SM_DISPLAY_BALANCE" = "YES" ]; then
    if { [ "$DGB_BLOCKSYNC_PERC" = "100 " ] && [ "$DGB_WALLET_BALANCE" != "" ]; } || \
       { [ "$DGB_DUAL_NODE" = "YES" ] && [ "$DGB2_BLOCKSYNC_PERC" = "100 " ] && [ "$DGB2_WALLET_BALANCE" != "" ]; }; then
        wallet_row_available="YES"
    fi
fi
# The footer only mentions W while there is a row to hide, so rebuild it when that changes
if [ "$wallet_row_available" != "$wallet_row_available_shown" ]; then
    wallet_row_available_shown=$wallet_row_available
    generate_quit_message="yes"
    generate_quit_message_with_porttest="yes"
fi
quit_message_wallet=""
if [ "$wallet_row_available" = "YES" ]; then
    if [ "$SM_HIDE_BALANCE" = "YES" ]; then
        quit_message_wallet=" ${dbcol_bld}W${dbcol_rst} to show wallet balance."
    else
        quit_message_wallet=" ${dbcol_bld}W${dbcol_rst} to hide wallet balance."
    fi
fi

# generate quit message
if [ "$generate_quit_message" = "yes" ]; then
    quit_message_text="${dbcol_bld}Ctrl-C${dbcol_rst} or ${dbcol_bld}Q${dbcol_rst} to quit. ${dbcol_bld}N${dbcol_rst} to $( [ "$SM_HIDE_NETWORK" = "YES" ] && echo "show" || echo "hide" ) Network.${quit_message_wallet}"
    quit_message=$(center_quit_message "$quit_message_text")
    generate_quit_message="no"
fi

# generate quit message with port test
if [ "$generate_quit_message_with_porttest" = "yes" ]; then
    quit_message_text="${dbcol_bld}Ctrl-C${dbcol_rst} or ${dbcol_bld}Q${dbcol_rst} to quit. ${dbcol_bld}P${dbcol_rst} to $( [ "$port_test_due" = "YES" ] && echo "test open ports" || echo "test ports again" ). ${dbcol_bld}N${dbcol_rst} to $( [ "$SM_HIDE_NETWORK" = "YES" ] && echo "show" || echo "hide" ) Network.${quit_message_wallet}"
    quit_messsage_with_port_test=$(center_quit_message "$quit_message_text")
    generate_quit_message_with_porttest="no"
fi

# FORMAT URL POSITION IN HEADER

# Calculate the https://diginodetools URL position based on the Terminal width
term_width_2=$(tput cols)
if [ $term_width_2 -le 72 ]; then
    col_width_url_position_2=""
else
    col_width_url_position_2=$((((term_width_2 - 72) / 2) - 11))
    if [ $col_width_url_position_2 -le 22 ]; then
        col_width_url_position_spaces_2=$(printf '%*s' "$col_width_url_position_2")
    else
        col_width_url_position_spaces_2=$(printf '%*s' 22)
    fi
fi

if [ "$STARTUP_LOOP" = true ]; then
    printf "%b Buffering dashboard...\\n" "${INFO}"
fi

###################################################################
#### BUFFER DIGNODE DASHBOARD #####################################
###################################################################

# Double buffer output to reduce display flickering
# output=$(printf '\e[2J\e[H'; - old double buffer
output=$(tput cup 0 0;

#echo -e "${txtbld}"
printf "${txtbld}        ____   _         _   _   __            __     " && tput el && printf "\\n"          
printf "       / __ \ (_)____ _ (_) / | / /____   ____/ /___   " && tput el && printf "\\n"
printf "      / / / // // __ '// / /  |/ // __ \ / __  // _ \  ${txtrst}┳┓   ┓ ┓        ┓${txtbld}" && tput el && printf "\\n"
if [ $term_width -gt 97 ]; then
printf "     / /_/ // // /_/ // / / /|  // /_/ // /_/ //  __/  ${txtrst}┃┃┏┓┏┣┓┣┓┏┓┏┓┏┓┏┫${txtbld}${col_width_url_position_spaces_2}https://diginode.tools"  && tput el && printf "\\n"
else
printf "     / /_/ // // /_/ // / / /|  // /_/ // /_/ //  __/  ${txtrst}┃┃┏┓┏┣┓┣┓┏┓┏┓┏┓┏┫${txtbld}" && tput el && printf "\\n"
fi
printf "    /_____//_/ \__, //_/ /_/ |_/ \____/ \__,_/ \___/   ${txtrst}┻┛┗┻┛┛┗┗┛┗┛┗┻┛ ┗┻${txtbld}" && tput el && printf "\\n"
printf "               /____/                                  ${txtrst}"  && tput el && printf "\\n"                        
#echo ""  

### DEBUGGING ###

# Debug output
# echo "col_width_url_position: $col_width_url_position"
#echo ""

# DGB_CONNECTIONS_MSG="Warning: Low Connections!"
# DGB_CONNECTIONS=5
# DGB_BLOCKSYNC_PERC=72.63
# WALLET_BALANCE=1000.0000000
# DGB_NETWORK_CURRENT="TESTNET"
# DGB_STATUS="not_detected"

# Debugging:
#echo ""
#echo ""
#echo "Border Type: $border_type"
#echo ""
#echo "border_id: $border_id"
#echo "Variable name: ${border_id}"
#echo "Variable value: ${!border_id}"

#echo ""
#echo ""


# STATUS MONITOR DASHBOARD - GENERATE NODE TABLE

echo "$sm_row_01" # "╔" "═" "╦" "═" "╦" "═" "╗"

# STATUS MONITOR DASHBOARD - DIGIBYTE PRIMARY NODE

if [ "$DGB_STATUS" = "running" ]; then # Only display if primary DigiByte Node is running
    if [ "${DGB_CONNECTIONS:-0}" -le 8 ]; then
        printf " ║ DIGIBYTE NODE  ║    CONNECTIONS ║  " && printf "%-${col_width_dgb_connections_low}s %29s %-3s\n" "$DGB_CONNECTIONS Peers  ( In: $DGB_PEERS_IN | Out: $DGB_PEERS_OUT )" "[ ${txtbred}$DGB_CONNECTIONS_MSG${txtrst} ]" " ║ "
    else
        printf " ║ DIGIBYTE NODE  ║    CONNECTIONS ║  " && printf "%-${col_width_dgb_connections_max}s %13s %-3s\n" "$DGB_CONNECTIONS Peers  ( In: $DGB_PEERS_IN | Out: $DGB_PEERS_OUT )" "[ $DGB_CONNECTIONS_MSG ]" " ║ "
    fi
    # Choose the correct network chain border
    if [ "$dgb_chain_caps" = "MAINNET" ]; then
        echo "$sm_row_02_mainnet" # "║" "(MAINNET)" "╠" "═" "╬" "═" "╣"
    elif [ "$dgb_chain_caps" = "TESTNET" ]; then
        echo "$sm_row_02_testnet" # "║" "(TESTNET)" "╠" "═" "╬" "═" "╣"
    elif [ "$dgb_chain_caps" = "REGTEST" ]; then
        echo "$sm_row_02_regtest" # "║" "(REGTEST)" "╠" "═" "╬" "═" "╣"
    elif [ "$dgb_chain_caps" = "SIGNET" ]; then
        echo "$sm_row_02_signet" # "║" "(SIGNET)" "╠" "═" "╬" "═" "╣"
    fi

    # Display primary dgb node lowcon message
    if [ "$dgb_port_warn" = "YES" ]; then
        display_dgb_lowcon_msg
    fi

    # Store the disk space used by the currently running blockchain
    case "$DGB_NETWORK_CURRENT" in
        "MAINNET" ) DGB_BLOCKCHAIN_SIZE=$DGB_DATA_DISKUSED_MAIN_HR;;
        "TESTNET" ) DGB_BLOCKCHAIN_SIZE=$DGB_DATA_DISKUSED_TEST_HR;;
        "REGTEST" ) DGB_BLOCKCHAIN_SIZE=$DGB_DATA_DISKUSED_REGTEST_HR;;
        "SIGNET" ) DGB_BLOCKCHAIN_SIZE=$DGB_DATA_DISKUSED_SIGNET_HR;;
        # If an unknown flag is used...
        *) DGB_BLOCKCHAIN_SIZE="0Gb";;
    esac

    # While syncing, a SYNC HEADERS / SYNC BLOCKS row with a bar; once synced, BLOCK HEIGHT
    if ! display_sync_progress_row "$DGB_BLOCKSYNC_PERC" "$DGB_BLOCKSYNC_PROGRESS" "$DGB_BLOCKCOUNT_FORMATTED" "$DGB_BLOCKCHAIN_SIZE" "$DGB_HEADERS" "$DGB_NETWORK_HEIGHT" "$DGB_REINDEXING" "$DGB_SYNC_ETA"; then
        if [ $term_width -gt 90 ]; then 
            printf " ║                ║   BLOCK HEIGHT ║  " && printf "%-${col_width_dgb_blockheight_long}s %33s %-3s\n" "$DGB_BLOCKCOUNT_FORMATTED Blocks" "[ Synced: $DGB_BLOCKSYNC_PERC% | Size: ${DGB_BLOCKCHAIN_SIZE}b ]" " ║ "
        else
            printf " ║                ║   BLOCK HEIGHT ║  " && printf "%-${col_width_dgb_blockheight}s %19s %-3s\n" "$DGB_BLOCKCOUNT_FORMATTED Blocks" "[ Synced: $DGB_BLOCKSYNC_PERC% ]" " ║ "
        fi
    fi
    # A wallet being rescanned / an index being built (only while it is happening)
    display_wallet_rescan_row "$DGB_RESCAN_PROGRESS" "$DGB_RESCAN_WALLET" "$DGB_RESCAN_SECS"
    [ "$DGB_BLOCKSYNC_PROGRESS" = "synced" ] && display_index_build_row "$DGB_INDEX_NAME" "$DGB_INDEX_HEIGHT" "$DGB_BLOCKCOUNT_LOCAL"

    if [[ ( "$SM_DISPLAY_MAINNET_MEMPOOL" = "YES" && "$DGB_NETWORK_CURRENT" = "MAINNET" ) || ( "$SM_DISPLAY_TESTNET_MEMPOOL" = "YES" && "$DGB_NETWORK_CURRENT" = "TESTNET" ) ]]; then

        if [ "$DGB_MEMPOOL_LOADED" = true ] && [ "$DGB_BLOCKSYNC_PROGRESS" = "synced" ] && [ "$DGB_MEMPOOL_DISPLAY_COUNTER" -lt "$SM_MEMPOOL_DISPLAY_TIMEOUT" ]; then
            echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
            if [ "$DGB_MEMPOOL_TXES" = "0" ]; then
                printf " ║                ║        MEMPOOL ║  " && printf "%-${col_width_dgb_mempool}s %30s %-3s\n" "$DGB_MEMPOOL_TXES Transactions" "[ Total Fee: $DGB_MEMPOOL_TOTALFEE DGB ]" " ║ "
            elif [ "$DGB_MEMPOOL_TXES" = "1" ]; then
                if [ $term_width -gt 101 ]; then
                    printf " ║                ║        MEMPOOL ║  " && printf "%-${col_width_dgb_mempool}s %30s %-3s\n" "$DGB_MEMPOOL_TXES Transaction  ( $DGB_MEMPOOL_BYTES bytes )" "[ Total Fee: $DGB_MEMPOOL_TOTALFEE DGB ]" " ║ "
                else
                    printf " ║                ║        MEMPOOL ║  " && printf "%-${col_width_dgb_mempool}s %30s %-3s\n" "$DGB_MEMPOOL_TXES Transaction" "[ Total Fee: $DGB_MEMPOOL_TOTALFEE DGB ]" " ║ "
                fi
            else
                if [ $term_width -gt 105 ]; then
                    printf " ║                ║        MEMPOOL ║  " && printf "%-${col_width_dgb_mempool}s %30s %-3s\n" "$DGB_MEMPOOL_TXES Transactions  ( $DGB_MEMPOOL_BYTES bytes )" "[ Total Fee: $DGB_MEMPOOL_TOTALFEE DGB ]" " ║ "
                else
                    printf " ║                ║        MEMPOOL ║  " && printf "%-${col_width_dgb_mempool}s %30s %-3s\n" "$DGB_MEMPOOL_TXES Transactions" "[ Total Fee: $DGB_MEMPOOL_TOTALFEE DGB ]" " ║ "
                fi
            fi
        fi
    fi

    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
    if [ $term_width -gt 121 ]; then 
        printf " ║                ║    NODE UPTIME ║  " && printf "%-${col_width_dgb_uptime_long}s %19s %-3s\n" "$dgb_uptime" "[ Online Since: $dgb_online_since ]" " ║ "
    else
        printf " ║                ║    NODE UPTIME ║  " && printf "%-${col_width_dgb_uptime}s %-3s\n" "$dgb_uptime" " ║ "
    fi
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"

    # Setup ports message
    if grep -q ^"upnp=1" $DGB_CONF_FILE && [ "$DGB_TOR" = "on" ]; then
        DGB_UPNPTOR="  [ UPnP: On | Tor: On ]"
    elif grep -q ^"upnp=1" $DGB_CONF_FILE && [ "$DGB_TOR" = "off" ]; then
        DGB_UPNPTOR=" [ UPnP: On | Tor: Off ]"
    elif ! grep -q ^"upnp=1" $DGB_CONF_FILE && [ "$DGB_TOR" = "on" ]; then
        DGB_UPNPTOR=" [ UPnP: Off | Tor: On ]"
    else
        DGB_UPNPTOR="[ UPnP: Off | Tor: Off ]"
    fi

    if [ $term_width -gt 105 ]; then 
        printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports_longer}s %24s %-3s\n" "Listening Port: ${DGB_LISTEN_PORT}   RPC Port: $dgb_rpcport_display" "$DGB_UPNPTOR" " ║ "
    else
        printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports}s %-3s\n" "Listening Port: ${DGB_LISTEN_PORT}   RPC Port: $dgb_rpcport_display" " ║ "
    fi


    # Only display the DigiByte wallet balance if the user (a) wants it displayed AND (b) the blockchain has finished syncing AND (c) the wallet actually contains any DGB
    # AND (d) it hasn't been hidden with W
    if [ "$SM_DISPLAY_BALANCE" = "YES" ] && [ "$DGB_BLOCKSYNC_PERC" = "100 " ] && [ "$DGB_WALLET_BALANCE" != "" ] && [ "$SM_HIDE_BALANCE" != "YES" ]; then 
        echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"

        if [ "$DGB_NETWORK_CURRENT" = "TESTNET" ] || [ "$DGB_NETWORK_CURRENT" = "REGTEST" ]; then 
            printf " ║                ║ WALLET BALANCE ║  " && printf "%-${col_width_dgb_wallet_balance}s %-3s\n" "$DGB_WALLET_BALANCE DGBT" " ║ "
        else
            printf " ║                ║ WALLET BALANCE ║  " && printf "%-${col_width_dgb_wallet_balance}s %-3s\n" "$DGB_WALLET_BALANCE DGB" " ║ "
        fi
    fi

    echo "$sm_row_03" # "╠" "═" "╬" "═" "╬" "═" "╣"

fi

if [ "$DGB_STATUS" = "stopped" ]; then # Only display if primary DigiByte Node is stopped running
    if [ "$DGB_DUAL_NODE" = "YES" ]; then
        printf " ║ DIGIBYTE NODE  ║  NODE 1 STATUS ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "${txtbred}DigiByte $dgb_chain_caps Node is not running.${txtrst}" " ║ "
    else
        printf " ║ DIGIBYTE NODE  ║         STATUS ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "${txtbred}DigiByte $dgb_chain_caps Node is not running.${txtrst}" " ║ "
    fi
    echo "$sm_row_03" # "╠" "═" "╬" "═" "╬" "═" "╣"
fi

if [ "$DGB_STATUS" = "not_detected" ]; then # Only display if primary DigiByte Node is not detected
    printf " ║ DIGIBYTE NODE  ║         STATUS ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "${txtbred}DigiByte Node not detected.${txtrst}" " ║ "
    echo "$sm_row_03" # "╠" "═" "╬" "═" "╬" "═" "╣"
fi

if [ "$DGB_STATUS" = "startingup" ]; then # Only display if secondary DigiByte Node is starting
    printf " ║ DIGIBYTE NODE  ║         STATUS ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "${txtbylw}DigiByte $dgb_chain_caps Node $( [[ "$DGB_ERROR_MSG" == Busy* ]] && echo "is busy and not responding." || echo "is currently starting up." )${txtrst}" " ║ "
    # Spinner, so you can see the Dashboard is still working while the node starts up or is busy
    printf " ║ $dgb_chain_firstcol ║                ║  " && printf "%-14s %s %-$((col_width_dgb_startingup - 5))s %-3s\n" "Please wait..." "$(dgb_spinner_frame $DGB_SPINNER_I)" "${txtbwht}$DGB_ERROR_MSG${txtrst}" " ║ "

    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"

    if grep -q ^"upnp=1" $DGB_CONF_FILE; then
        if [ $term_width -gt 99 ]; then 
            printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports_long}s %16s %-3s\n" "Listening Port: ${DGB_LISTEN_PORT}   RPC Port: $dgb_rpcport_display" " [ UPnP: On ]" " ║ "
        else
            printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports}s %-3s\n" "Listening Port: ${DGB_LISTEN_PORT}   RPC Port: $dgb_rpcport_display" " ║ "
        fi
    else
        if [ $term_width -gt 100 ]; then 
            printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports_long}s %16s %-3s\n" "Listening Port: ${DGB_LISTEN_PORT}   RPC Port: $dgb_rpcport_display" "[ UPnP: Off ]" " ║ "
        else
            printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports}s %-3s\n" "Listening Port: ${DGB_LISTEN_PORT}   RPC Port: $dgb_rpcport_display" " ║ "
        fi
    fi
    echo "$sm_row_03" # "╠" "═" "╬" "═" "╬" "═" "╣"
fi

# STATUS MONITOR DASHBOARD - DIGIBYTE SECONDARY NODE

if [ "$DGB_DUAL_NODE" = "YES" ]; then

    if [ "$DGB2_STATUS" = "running" ]; then # Only display if secondary DigiByte Node is running
        if [ "${DGB2_CONNECTIONS:-0}" -le 8 ]; then
            printf " ║ DIGIBYTE NODE  ║    CONNECTIONS ║  " && printf "%-${col_width_dgb_connections_low}s %29s %-3s\n" "$DGB2_CONNECTIONS Peers  ( In: $DGB2_PEERS_IN | Out: $DGB2_PEERS_OUT )" "[ ${txtbred}$DGB2_CONNECTIONS_MSG${txtrst} ]" " ║ "
        else
            printf " ║ DIGIBYTE NODE  ║    CONNECTIONS ║  " && printf "%-${col_width_dgb_connections_max}s %13s %-3s\n" "$DGB2_CONNECTIONS Peers  ( In: $DGB2_PEERS_IN | Out: $DGB2_PEERS_OUT )" "[ $DGB2_CONNECTIONS_MSG ]" " ║ "
        fi
        # Display the TESTNET network chain border
        echo "$sm_row_02_testnet" # "║" "(TESTNET)" "╠" "═" "╬" "═" "╣"

        # Display primary dgb node lowcon message
        if [ "$dgb2_port_warn" = "YES" ]; then
            display_dgb2_lowcon_msg
        fi

        # Store testnet blockchain size
        DGB2_BLOCKCHAIN_SIZE=$DGB_DATA_DISKUSED_TEST_HR

        # While syncing, a SYNC HEADERS / SYNC BLOCKS row with a bar; once synced, BLOCK HEIGHT
        if ! display_sync_progress_row "$DGB2_BLOCKSYNC_PERC" "$DGB2_BLOCKSYNC_PROGRESS" "$DGB2_BLOCKCOUNT_FORMATTED" "$DGB2_BLOCKCHAIN_SIZE" "$DGB2_HEADERS" "$DGB2_NETWORK_HEIGHT" "$DGB2_REINDEXING" "$DGB2_SYNC_ETA"; then
            if [ $term_width -gt 90 ]; then 
                printf " ║                ║   BLOCK HEIGHT ║  " && printf "%-${col_width_dgb_blockheight_long}s %33s %-3s\n" "$DGB2_BLOCKCOUNT_FORMATTED Blocks" "[ Synced: $DGB2_BLOCKSYNC_PERC% | Size: ${DGB2_BLOCKCHAIN_SIZE}b ]" " ║ "
            else
                printf " ║                ║   BLOCK HEIGHT ║  " && printf "%-${col_width_dgb_blockheight}s %19s %-3s\n" "$DGB2_BLOCKCOUNT_FORMATTED Blocks" "[ Synced: $DGB2_BLOCKSYNC_PERC% ]" " ║ "
            fi
        fi
        # A wallet being rescanned / an index being built (only while it is happening)
        display_wallet_rescan_row "$DGB2_RESCAN_PROGRESS" "$DGB2_RESCAN_WALLET" "$DGB2_RESCAN_SECS"
        [ "$DGB2_BLOCKSYNC_PROGRESS" = "synced" ] && display_index_build_row "$DGB2_INDEX_NAME" "$DGB2_INDEX_HEIGHT" "$DGB2_BLOCKCOUNT_LOCAL"


        if [ "$SM_DISPLAY_TESTNET_MEMPOOL" = "YES" ] && [ "$DGB2_MEMPOOL_LOADED" = true ] && [ "$DGB2_BLOCKSYNC_PROGRESS" = "synced" ] && [ "$DGB2_MEMPOOL_DISPLAY_COUNTER" -lt "$SM_MEMPOOL_DISPLAY_TIMEOUT" ]; then
            echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
            if [ "$DGB2_MEMPOOL_TXES" = "0" ]; then
                printf " ║                ║        MEMPOOL ║  " && printf "%-${col_width_dgb_mempool}s %30s %-3s\n" "$DGB2_MEMPOOL_TXES Transactions" "[ Total Fee: $DGB2_MEMPOOL_TOTALFEE DGB ]" " ║ "
            elif [ "$DGB_MEMPOOL_TXES" = "1" ]; then
                if [ $term_width -gt 101 ]; then
                    printf " ║                ║        MEMPOOL ║  " && printf "%-${col_width_dgb_mempool}s %30s %-3s\n" "$DGB2_MEMPOOL_TXES Transaction  ( $DGB2_MEMPOOL_BYTES bytes )" "[ Total Fee: $DGB2_MEMPOOL_TOTALFEE DGB ]" " ║ "
                else
                    printf " ║                ║        MEMPOOL ║  " && printf "%-${col_width_dgb_mempool}s %30s %-3s\n" "$DGB2_MEMPOOL_TXES Transaction" "[ Total Fee: $DGB2_MEMPOOL_TOTALFEE DGB ]" " ║ "
                fi
            else
                if [ $term_width -gt 105 ]; then
                    printf " ║                ║        MEMPOOL ║  " && printf "%-${col_width_dgb_mempool}s %30s %-3s\n" "$DGB2_MEMPOOL_TXES Transactions  ( $DGB2_MEMPOOL_BYTES bytes )" "[ Total Fee: $DGB2_MEMPOOL_TOTALFEE DGB ]" " ║ "
                else
                    printf " ║                ║        MEMPOOL ║  " && printf "%-${col_width_dgb_mempool}s %30s %-3s\n" "$DGB2_MEMPOOL_TXES Transactions" "[ Total Fee: $DGB2_MEMPOOL_TOTALFEE DGB ]" " ║ "
                fi
            fi
        fi

        echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
        if [ $term_width -gt 121 ]; then 
            printf " ║                ║    NODE UPTIME ║  " && printf "%-${col_width_dgb_uptime_long}s %19s %-3s\n" "$dgb2_uptime" "[ Online Since: $dgb2_online_since ]" " ║ "
        else
            printf " ║                ║    NODE UPTIME ║  " && printf "%-${col_width_dgb_uptime}s %-3s\n" "$dgb2_uptime" " ║ "
        fi
        echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"

        # Setup ports message
        if grep -q ^"upnp=1" $DGB_CONF_FILE && [ "$DGB2_TOR" = "on" ]; then
            DGB2_UPNPTOR="  [ UPnP: On | Tor: On ]"
        elif grep -q ^"upnp=1" $DGB_CONF_FILE && [ "$DGB2_TOR" = "off" ]; then
            DGB2_UPNPTOR=" [ UPnP: On | Tor: Off ]"
        elif ! grep -q ^"upnp=1" $DGB_CONF_FILE && [ "$DGB2_TOR" = "on" ]; then
            DGB2_UPNPTOR=" [ UPnP: Off | Tor: On ]"
        else
            DGB2_UPNPTOR="[ UPnP: Off | Tor: Off ]"
        fi

        if [ $term_width -gt 105 ]; then 
            printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports_longer}s %24s %-3s\n" "Listening Port: ${DGB2_LISTEN_PORT}   RPC Port: $dgb2_rpcport_display" "$DGB2_UPNPTOR" " ║ "
        else
            printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports}s %-3s\n" "Listening Port: ${DGB2_LISTEN_PORT}   RPC Port: $dgb2_rpcport_display" " ║ "
        fi 

        # Only display the DigiByte wallet balance if the user (a) wants it displayed AND (b) the blockchain has finished syncing AND (c) the wallet actually contains any DGB
        # AND (d) it hasn't been hidden with W
        if [ "$SM_DISPLAY_BALANCE" = "YES" ] && [ "$DGB2_BLOCKSYNC_PERC" = "100 " ] && [ "$DGB2_WALLET_BALANCE" != "" ] && [ "$SM_HIDE_BALANCE" != "YES" ]; then 
            echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
            printf " ║                ║ WALLET BALANCE ║  " && printf "%-${col_width_dgb_wallet_balance}s %-3s\n" "$DGB2_WALLET_BALANCE DGBT" " ║ "
        fi

        echo "$sm_row_03" # "╠" "═" "╬" "═" "╬" "═" "╣"

    fi

    if [ "$DGB2_STATUS" = "stopped" ]; then # Only display if secondary DigiByte Node is stopped running
        
        printf " ║ DIGIBYTE NODE  ║  NODE 2 STATUS ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "${txtbred}DigiByte TESTNET Node is not running.${txtrst}" " ║ "
        echo "$sm_row_03" # "╠" "═" "╬" "═" "╬" "═" "╣"
    fi

    if [ "$DGB2_STATUS" = "startingup" ]; then # Only display if secondary DigiByte Node (TESTNET) is starting up
        printf " ║ DIGIBYTE NODE  ║         STATUS ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "${txtbylw}DigiByte TESTNET Node $( [[ "$DGB2_ERROR_MSG" == Busy* ]] && echo "is busy and not responding." || echo "is currently starting up." )${txtrst}" " ║ "
        printf " ║ (TESTNET)      ║                ║  " && printf "%-14s %s %-$((col_width_dgb_startingup - 5))s %-3s\n" "Please wait..." "$(dgb_spinner_frame $DGB2_SPINNER_I)" "${txtbwht}$DGB2_ERROR_MSG${txtrst}" " ║ "

        echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
        if grep -q ^"upnp=1" $DGB_CONF_FILE; then
            if [ $term_width -gt 99 ]; then 
                printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports_long}s %16s %-3s\n" "Listening Port: ${DGB2_LISTEN_PORT}   RPC Port: $dgb2_rpcport_display" " [ UPnP: On ]" " ║ "
            else
                printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports}s %-3s\n" "Listening Port: ${DGB2_LISTEN_PORT}   RPC Port: $dgb2_rpcport_display" " ║ "
            fi
        else
            if [ $term_width -gt 100 ]; then 
                printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports_long}s %16s %-3s\n" "Listening Port: ${DGB2_LISTEN_PORT}   RPC Port: $dgb2_rpcport_display" "[ UPnP: Off ]" " ║ "
            else
                printf " ║                ║          PORTS ║  " && printf "%-${col_width_dgb_ports}s %-3s\n" "Listening Port: ${DGB2_LISTEN_PORT}   RPC Port: $dgb2_rpcport_display" " ║ "
            fi
        fi
        echo "$sm_row_03" # "╠" "═" "╬" "═" "╬" "═" "╣"
    fi

fi

# STATUS MONITOR DASHBOARD - DIGIASSET NODE

if [ "$DGA_STATUS" = "running" ] && [ "$DGA_CONSOLE_QUERY" != "" ]; then
    format_dga_console

elif [ "$DGA_STATUS" = "stopped" ]; then
    printf " ║ DIGIASSET NODE ║         STATUS ║  " && printf "%-${col_width_dgb_status}s %-3s\n" "${txtbred}DigiAsset Node is not running.${txtrst}" " ║ "
elif [ "$DGA_STATUS" = "not_detected" ]; then
     # DigiAsset Core isn't supported yet, so there is no DigiAsset row (Olly 2026-11-30; until 2026-11-30 it asked people
     # who aren't sponsors to sponsor DigiNode Tools to get it). The line above is the divider that ends the section
     # before (the same width), so go back up and draw the table's bottom edge over it.
     # (Every DigiByte Node section ends with that divider; with any other status, show a plain row instead.)
     if [[ "$DGB_STATUS" =~ ^(running|stopped|not_detected|startingup)$ ]]; then
         printf '\e[1A' && echo "$sm_row_05"
         dga_row_hidden="yes"
     else
         printf " ║ DIGIASSET NODE ║         STATUS ║  " && printf "%-${col_width_dgb_status_nocolor}s %-3s\n" "DigiAsset Core support is on its way." " ║ "
     fi
fi

[ "$dga_row_hidden" = "yes" ] || echo "$sm_row_05" # "╚" "═" "╩" "═" "╩" "═" "╝"
dga_row_hidden=""


# STATUS MONITOR DASHBOARD - SOFTWARE

### START DEBUGGING ###

#DGNT_UPDATE_AVAILABLE="yes"
#DGB_UPDATE_AVAILABLE="yes"
#DGB_PRERELEASE="YES"
#IPFS_UPDATE_AVAILABLE="yes"
#NODEJS_UPDATE_AVAILABLE="yes"
#NODEJS_VER_RELEASE="16.20.200"
#DGA_UPDATE_AVAILABLE="yes"

### END DEBUGGING ###


echo "$sm_row_06" # "╔" "═" "═" "═" "╦" "═" "╗"

if [ "$DGNT_UPDATE_AVAILABLE" = "yes" ]; then
    dgnt_upd_leftcol=" ║ SOFTWARE       ║  "
    dgnt_upd_maincol="DigiNode Tools $DGNT_VER_LOCAL_DISPLAY"

    if [ $term_width -gt 111 ]; then 
        dgnt_upd_rightcol="${dbcol_bgrn}Update Available: DigiNode Tools v$DGNT_VER_RELEASE${dbcol_rst}"
        db_content_c1_c2_c3f_c4 "$dgnt_upd_leftcol" "$dgnt_upd_maincol" "$dgnt_upd_rightcol"
    elif [ $term_width -gt 97 ]; then
        dgnt_upd_rightcol="${dbcol_bgrn}Update Available: v$DGNT_VER_RELEASE${dbcol_rst}"
        db_content_c1_c2_c3f_c4 "$dgnt_upd_leftcol" "$dgnt_upd_maincol" "$dgnt_upd_rightcol"
    else
        dgnt_upd_rightcol="${dbcol_bgrn}Update: v$DGNT_VER_RELEASE${dbcol_rst}"
        db_content_c1_c2_c3f_c4 "$dgnt_upd_leftcol" "$dgnt_upd_maincol" "$dgnt_upd_rightcol"
    fi
else
    printf " ║ SOFTWARE       ║  " && printf "%-${col_width_software_noupdate}s %-3s\n" "DigiNode Tools $DGNT_VER_LOCAL_DISPLAY" " ║ "
fi
# printf "  ║               ╠════════════════════════════════════════════════════╣\\n"
if [ "$DGB_VER_LOCAL" != "" ]; then
    if [ "$DGB_UPDATE_AVAILABLE" = "yes" ]; then
        sw_upd_leftcol=" ║                ║  "
        if [ "$DGB_PRERELEASE" = "YES" ]; then

            if [ $term_width -gt 111 ]; then 
                dgb_upd_maincol="DigiByte Core v$DGB_VER_LOCAL (Pre-Release)"
                dgb_upd_rightcol="${dbcol_bgrn}Update Available: DigiByte Core v$DGB_VER_GITHUB${dbcol_rst}"
                db_content_c1_c2_c3f_c4 "$sw_upd_leftcol" "$dgb_upd_maincol" "$dgb_upd_rightcol"
            elif [ $term_width -gt 99 ]; then
                dgb_upd_maincol="DigiByte Core v$DGB_VER_LOCAL (Pre-Release)"
                dgb_upd_rightcol="${dbcol_bgrn}Update Available: v$DGB_VER_GITHUB${dbcol_rst}"
                db_content_c1_c2_c3f_c4 "$sw_upd_leftcol" "$dgb_upd_maincol" "$dgb_upd_rightcol"
            elif [ $term_width -gt 90 ]; then
                dgb_upd_maincol="DigiByte Core v$DGB_VER_LOCAL (Pre-Release)"
                dgb_upd_rightcol="${dbcol_bgrn}Update: v$DGB_VER_GITHUB${dbcol_rst}"
                db_content_c1_c2_c3f_c4 "$sw_upd_leftcol" "$dgb_upd_maincol" "$dgb_upd_rightcol"
            else
                dgb_upd_maincol="DigiByte Core v$DGB_VER_LOCAL (PR)"
                dgb_upd_rightcol="${dbcol_bgrn}Update: v$DGB_VER_GITHUB${dbcol_rst}"
                db_content_c1_c2_c3f_c4 "$sw_upd_leftcol" "$dgb_upd_maincol" "$dgb_upd_rightcol"
            fi    
        else   
            if [ $term_width -gt 111 ]; then 
                dgb_upd_maincol="DigiByte Core v$DGB_VER_LOCAL"
                dgb_upd_rightcol="${dbcol_bgrn}Update Available: DigiByte Core v$DGB_VER_GITHUB${dbcol_rst}"
                db_content_c1_c2_c3f_c4 "$sw_upd_leftcol" "$dgb_upd_maincol" "$dgb_upd_rightcol"
            elif [ $term_width -gt 97 ]; then
                dgb_upd_maincol="DigiByte Core v$DGB_VER_LOCAL"
                dgb_upd_rightcol="${dbcol_bgrn}Update Available: v$DGB_VER_GITHUB${dbcol_rst}"
                db_content_c1_c2_c3f_c4 "$sw_upd_leftcol" "$dgb_upd_maincol" "$dgb_upd_rightcol"
            else
                dgb_upd_maincol="DigiByte Core v$DGB_VER_LOCAL"
                dgb_upd_rightcol="${dbcol_bgrn}Update: v$DGB_VER_GITHUB${dbcol_rst}"
                db_content_c1_c2_c3f_c4 "$sw_upd_leftcol" "$dgb_upd_maincol" "$dgb_upd_rightcol"
            fi   
        fi
    else
        if [ "$DGB_PRERELEASE" = "YES" ]; then
            printf " ║                ║  " && printf "%-${col_width_software_noupdate}s %-3s\n" "DigiByte Core v$DGB_VER_LOCAL (Pre-Release)" " ║ "
        else
            printf " ║                ║  " && printf "%-${col_width_software_noupdate}s %-3s\n" "DigiByte Core v$DGB_VER_LOCAL" " ║ "
        fi
    fi
fi
# printf "  ║               ╠════════════════════════════════════════════════════╣\\n"
if [ "$IPFS_VER_LOCAL" != "" ]; then
  if [ "$IPFS_UPDATE_AVAILABLE" = "yes" ]; then
    if [ $term_width -gt 111 ]; then 
        printf " ║                ║  " && printf "%-${col_width_software_kubo_wide}s %50s %-3s\n" "IPFS Kubo v$IPFS_VER_LOCAL" "[ ${txtbgrn}Update Available: IPFS Kubo v$IPFS_VER_RELEASE${txtrst} ]" " ║ "
    elif [ $term_width -gt 97 ]; then
        printf " ║                ║  " && printf "%-${col_width_software}s %35s %3s\n" "IPFS Kubo v$IPFS_VER_LOCAL" "[ ${txtbgrn}Update Available: v$IPFS_VER_RELEASE${txtrst} ]" " ║ "
    else
        printf " ║                ║  " && printf "%-${col_width_software_narrow}s %27s %3s\n" "IPFS Kubo v$IPFS_VER_LOCAL" "[ ${txtbgrn}Update: v$IPFS_VER_RELEASE${txtrst} ]" " ║ "
    fi
  else
    printf " ║                ║  " && printf "%-${col_width_software_noupdate}s %-3s\n" "IPFS Kubo v$IPFS_VER_LOCAL" " ║ "
  fi
fi
# printf "  ║               ╠════════════════════════════════════════════════════╣\\n"
if [ "$NODEJS_VER_LOCAL" != "" ]; then
  if [ "$NODEJS_UPDATE_AVAILABLE" = "yes" ]; then
    if [ $term_width -gt 111 ]; then 
        printf " ║                ║  " && printf "%-${col_width_software_node_wide}s %50s %-3s\n" "NodeJS v$NODEJS_VER_LOCAL" "[ ${txtbgrn}Update Available: NodeJS v$NODEJS_VER_RELEASE${txtrst} ]" " ║ "
    elif [ $term_width -gt 97 ]; then
        printf " ║                ║  " && printf "%-${col_width_software_node}s %42s %3s\n" "NodeJS v$NODEJS_VER_LOCAL" "[ ${txtbgrn}Update Available: v$NODEJS_VER_RELEASE${txtrst} ]" " ║ "
    else
        printf " ║                ║  " && printf "%-${col_width_software_node_narrow}s %35s %3s\n" "NodeJS v$NODEJS_VER_LOCAL" "[ ${txtbgrn}Update: v$NODEJS_VER_RELEASE${txtrst} ]" " ║ "
    fi
  else
    printf " ║                ║  " && printf "%-${col_width_software_noupdate}s %-3s\n" "NodeJS v$NODEJS_VER_LOCAL" " ║ "
  fi
fi
# printf "  ║               ╠════════════════════════════════════════════════════╣\\n"
if [ "$DGA_VER_LOCAL" != "" ]; then
  if [ "$DGA_UPDATE_AVAILABLE" = "yes" ]; then
    if [ $term_width -gt 111 ]; then 
        printf " ║                ║  " && printf "%-${col_width_software_dga_wide}s %50s %-3s\n" "DigiAsset Node v$DGA_VER_LOCAL" "[ ${txtbgrn}Update Available: DigiAsset Node v$DGA_VER_RELEASE${txtrst} ]" " ║ "
    elif [ $term_width -gt 97 ]; then
        printf " ║                ║  " && printf "%-${col_width_software_dga}s %35s %3s\n" "DigiAsset Node v$DGA_VER_LOCAL" "[ ${txtbgrn}Update Available: v$DGA_VER_RELEASE${txtrst} ]" " ║ "
    else
        printf " ║                ║  " && printf "%-${col_width_software_dga_narrow}s %27s %3s\n" "DigiAsset Node v$DGA_VER_LOCAL" "[ ${txtbgrn}Update: v$DGA_VER_RELEASE${txtrst} ]" " ║ "
    fi
  else
    printf " ║                ║  " && printf "%-${col_width_software_noupdate}s %-3s\n" "DigiAsset Node v$DGA_VER_LOCAL" " ║ "
  fi
fi

echo "$sm_row_08" # "╚" "═" "╩" "═" "═" "═" "╝"


# Print empty line
# printf "%${term_width}s\n"



# STATUS MONITOR DASHBOARD - NETWORK - IP4 ADDRESS

# NETWORK DEBUGGING:
#IP4_EXTERNAL="OFFLINE"
#IP4_INTERNAL="OFFLINE"

echo "$sm_row_01" # "╔" "═" "╦" "═" "╦" "═" "╗"

# The network section shows your IP and onion addresses. Press N to hide it completely, e.g. before sharing a
# screenshot (the box then starts with the SYSTEM section).
if [ "$SM_HIDE_NETWORK" != "YES" ]; then

    ip4_leftcol=" ║ NETWORK        ║    IP4 ADDRESS ║  "
    ip4_int_off_ext_off="Internal: ${dbcol_bred}$IP4_INTERNAL${dbcol_rst}   External: ${dbcol_bred}$IP4_EXTERNAL${dbcol_rst}"
    ip4_int_on_ext_off="Internal: $IP4_INTERNAL   External: ${dbcol_bred}$IP4_EXTERNAL${dbcol_rst}"
    ip4_int_off_ext_on="Internal: ${dbcol_bred}$IP4_INTERNAL${dbcol_rst}   External: $IP4_EXTERNAL"
    ip4_int_on_ext_on="Internal: $IP4_INTERNAL   External: $IP4_EXTERNAL"
    ip4_ext_only="External: $IP4_EXTERNAL"

    # Display IP4 addresses
    if [ "$IP4_EXTERNAL" = "OFFLINE" ] && [ "$IP4_INTERNAL" = "OFFLINE" ]; then # Only display if there is no external IP i.e. we are offline
        db_content_c1_c2_c3f "$ip4_leftcol" "$ip4_int_off_ext_off"
    elif [ "$IP4_EXTERNAL" = "OFFLINE" ]; then # Only display if there is no external IP i.e. we are offline
        db_content_c1_c2_c3f "$ip4_leftcol" "$ip4_int_on_ext_off"
    elif [ "$IP4_INTERNAL" = "OFFLINE" ]; then # Only display if there is no external IP i.e. we are offline
        db_content_c1_c2_c3f "$ip4_leftcol" "$ip4_int_off_ext_on"
    elif [ "$IP4_EXTERNAL" = "$IP4_INTERNAL" ]; then # Only display external IP if the internal & external are both the same (i.e. we are on a server with a public IP)
        db_content_c1_c2_c3f "$ip4_leftcol" "$ip4_ext_only"
    else
        db_content_c1_c2_c3f "$ip4_leftcol" "$ip4_int_on_ext_on"
    fi


    # STATUS MONITOR DASHBOARD - NETWORK - IP6 ADDRESS

    if [ "$IP6_LINKLOCAL" != "" ] && [ "$IP6_GUA" != "" ]; then 

        echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"

        # Setup IP6 display array
        ip6_leftcol=" ║                ║    IP6 ADDRESS ║  "
        ip6_leftcol2=" ║                ║                ║  "
        ip6_1st_part="Link-Local: ${IP6_LINKLOCAL:-unavailable}   GUA: ${IP6_GUA:-unavailable}"
        ip6_1st_part_width=${#ip6_1st_part}
        ip6_1st_part_l1="Link-Local: ${IP6_LINKLOCAL:-unavailable}"
        ip6_1st_part_l2="GUA: ${IP6_GUA:-unavailable}"

        # Display first IP6 part
        if [ $term_width -gt $(( ip6_1st_part_width + combined_col1_2_width + right_border_width )) ]; then
            db_content_c1_c2_c3f "$ip6_leftcol" "$ip6_1st_part"
        else
            db_content_c1_c2_c3f "$ip6_leftcol" "$ip6_1st_part_l1"
            db_content_c1_c2_c3f "$ip6_leftcol2" "$ip6_1st_part_l2"
        fi

        # If public IP6 is the same as GUA then remove it
        if [ "$IP6_GUA" = "$IP6_EXTERNAL" ]; then
            IP6_EXTERNAL=""
        fi

        # Setup ip6 second part if needed
        if [ "$IP6_EXTERNAL" != "" ] && [ "$IP6_ULA" != "" ]; then
            ip6_2nd_part="ULA: ${IP6_ULA}  External: ${IP6_EXTERNAL}"
            ip6_2nd_part_width=${#ip6_2nd_part}
            ip6_2nd_part_l1="External: ${IP6_EXTERNAL}"
            ip6_2nd_part_l2="ULA: $IP6_ULA"
            # Display second IP6 part
            if [ $term_width -gt $(( ip6_2nd_part_width + combined_col1_2_width + right_border_width )) ]; then
                db_content_c1_c2_c3f "$ip6_leftcol2" "$ip6_2nd_part"
            else
                db_content_c1_c2_c3f "$ip6_leftcol2" "$ip6_2nd_part_l1"
                db_content_c1_c2_c3f "$ip6_leftcol2" "$ip6_2nd_part_l2"
            fi
        elif [ "$IP6_EXTERNAL" != "" ]; then
            ip6_2nd_part="External: ${IP6_EXTERNAL}"
            db_content_c1_c2_c3f "$ip6_leftcol2" "$ip6_2nd_part"
        elif [ "$IP6_ULA" != "" ]; then
            ip6_2nd_part="ULA: $IP6_ULA"
            db_content_c1_c2_c3f "$ip6_leftcol2" "$ip6_2nd_part"
        fi

    fi

    # echo "$sm_row_03" # "╠" "═" "╬" "═" "╬" "═" "╣"


    # STATUS MONITOR DASHBOARD - NETWORK - ONION ADDRESS

    if [ "$DGB_ONION_ADDRESS" != "" ] || [ "$DGB2_ONION_ADDRESS" != "" ]; then 

        echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"

        # Setup IP6 display array
        onion_leftcol=" ║                ║  ONION ADDRESS ║  "
        onion_leftcol2=" ║                ║                ║  "

        onion_dgb1="$dgb_tor_address_label ${DGB_ONION_ADDRESS:-unavailable}"
        onion_dgb1_width=${#onion_dgb1}
        onion_dgb1_short="$dgb_tor_address_label_short ${DGB_ONION_ADDRESS:-unavailable}"
        onion_dgb1_short_width=${#onion_dgb1_short}
        onion_dgb1_shortest="$dgb_tor_address_label_shortest ${DGB_ONION_ADDRESS:-unavailable}"

        onion_dgb2="DigiByte Testnet: ${DGB2_ONION_ADDRESS:-unavailable}"
        onion_dgb2_width=${#onion_dgb2}
        onion_dgb2_short="Testnet: ${DGB2_ONION_ADDRESS:-unavailable}"
        onion_dgb2_short_width=${#onion_dgb2_short}
        onion_dgb2_shortest="TN: ${DGB2_ONION_ADDRESS:-unavailable}"

        # Display both mainnet and testnet
        if [ "$DGB_ONION_ADDRESS" != "" ] && [ "$DGB2_ONION_ADDRESS" != "" ] && [ "$DGB_STATUS" = "running" ] && [ "$DGB2_STATUS" = "running" ]; then
            if [ $term_width -gt $(( onion_dgb1_width + combined_col1_2_width + right_border_width )) ]; then
                db_content_c1_c2_c3f "$onion_leftcol" "$onion_dgb1"
                db_content_c1_c2_c3f "$onion_leftcol2" "$onion_dgb2"
            elif [ $term_width -gt $(( onion_dgb1_short_width + combined_col1_2_width + right_border_width )) ]; then
                db_content_c1_c2_c3f "$onion_leftcol" "$onion_dgb1_short"
                db_content_c1_c2_c3f "$onion_leftcol2" "$onion_dgb2_short"
            else
                db_content_c1_c2_c3f "$onion_leftcol" "$onion_dgb1_shortest"
                db_content_c1_c2_c3f "$onion_leftcol2" "$onion_dgb2_shortest"
            fi
        # Display primary node only
        elif [ "$DGB_ONION_ADDRESS" != "" ] && [ "$DGB2_ONION_ADDRESS" = "" ] && [ "$DGB_STATUS" = "running" ]; then
            if [ $term_width -gt $(( onion_dgb1_width + combined_col1_2_width + right_border_width )) ]; then
                db_content_c1_c2_c3f "$onion_leftcol" "$onion_dgb1"
            elif [ $term_width -gt $(( onion_dgb1_short_width + combined_col1_2_width + right_border_width )) ]; then
                db_content_c1_c2_c3f "$onion_leftcol" "$onion_dgb1_short"
            else
                db_content_c1_c2_c3f "$onion_leftcol" "$onion_dgb1_shortest"
            fi
        # Display secondary node only (testnet)
        elif [ "$DGB_ONION_ADDRESS" = "" ] && [ "$DGB2_ONION_ADDRESS" != "" ]  && [ "$DGB2_STATUS" = "running" ]; then
            if [ $term_width -gt $(( onion_dgb2_width + combined_col1_2_width + right_border_width )) ]; then
                db_content_c1_c2_c3f "$onion_leftcol" "$onion_dgb2"
            elif [ $term_width -gt $(( onion_dgb2_short_width + combined_col1_2_width + right_border_width )) ]; then
                db_content_c1_c2_c3f "$onion_leftcol" "$onion_dgb2_short"
            else
                db_content_c1_c2_c3f "$onion_leftcol" "$onion_dgb2_shortest"
            fi
        fi
    fi

    echo "$sm_row_03" # "╠" "═" "╬" "═" "╬" "═" "╣"

fi



# STATUS MONITOR DASHBOARD - SYSTEM - DEVICE

# "SYSTEM" goes on the first row of the section
sys_section_title=" ║ SYSTEM         ║"

if [ "$MODEL" != "" ]; then

    col_1_2_text="$sys_section_title         DEVICE ║  "
    col3_text="$MODEL"
    # On a narrow terminal, drop the board revision (" Rev 1.4") so it fits beside the RAM
    if [ "$MODELMEM" != "" ] && [ $(( ${#col_1_2_text} + ${#MODEL} + 1 + ${#MODELMEM} + 8 + right_border_width )) -gt "$term_width" ]; then
        col3_text="${MODEL% Rev *}"
    fi
    if [ "$MODELMEM" != "" ]; then
        col4_text="$MODELMEM RAM"
        db_content_c1_c2_c3f_c4 "$col_1_2_text" "$col3_text" "$col4_text"
    else
        db_content_c1_c2_c3f "$col_1_2_text" "$col3_text"
    fi
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
    sys_section_title=" ║                ║"

fi


# STATUS MONITOR DASHBOARD - SYSTEM - OS
# The operating system, with "64-bit" after it if there's room, and a newer version of it in the right column when
# there is one (checked once a day; ignored if the OS has been upgraded since)

if [ "$OS_NAME" != "" ]; then

    col_1_2_text="$sys_section_title             OS ║  "
    os_new=""
    if [ "$OS_NEW_VERSION" != "" ] && [ "$OS_NEW_VERSION_FOR" = "$OS_VERSION_ID" ]; then
        os_new="New: $OS_NEW_VERSION"
    fi
    # What fits: drop "64-bit" first, then shorten "New: 13 (trixie)" to "New: 13", then the name's "(codename)"
    os_space=$(( term_width - ${#col_1_2_text} - right_border_width - 1 ))
    os_full="$OS_NAME${OS_BITS:+ $OS_BITS}"
    os_short_name=$(echo "$OS_NAME" | sed 's/ ([^)]*)$//')
    os_short_new=$(echo "$os_new" | sed 's/ ([^)]*)$//')
    os_new_width=0
    [ "$os_new" != "" ] && os_new_width=$(( ${#os_new} + 4 ))   # the right column and its "[  ]"
    os_short_new_width=0
    [ "$os_new" != "" ] && os_short_new_width=$(( ${#os_short_new} + 4 ))
    if [ $(( ${#os_full} + os_new_width )) -le $os_space ]; then
        col3_text="$os_full"
    elif [ $(( ${#OS_NAME} + os_new_width )) -le $os_space ]; then
        col3_text="$OS_NAME"
    elif [ $(( ${#OS_NAME} + os_short_new_width )) -le $os_space ]; then
        col3_text="$OS_NAME"; os_new="$os_short_new"
    else
        col3_text="$os_short_name"; [ "$os_new" != "" ] && os_new="$os_short_new"
    fi
    if [ "$os_new" != "" ]; then
        db_content_c1_c2_c3f_c4 "$col_1_2_text" "$col3_text" "${dbcol_bylw}${os_new}${dbcol_rst}"
    else
        db_content_c1_c2_c3f "$col_1_2_text" "$col3_text"
    fi
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
    sys_section_title=" ║                ║"

fi


# STATUS MONITOR DASHBOARD - SYSTEM - DISK USAGE / MEMORY USAGE / SWAP USAGE

# The rows' text (the disk % is shown in red if it is 80% or over)
disk_row_1_2="$sys_section_title     DISK USAGE ║  "
if [ "$DGB_DATA_DISKUSED_PERC_CLEAN" -ge "80" ]; then
    disk_row_3="${DGB_DATA_DISKUSED_HR}b of ${DGB_DATA_DISKTOTAL_HR}b ( ${dbcol_bred}$DGB_DATA_DISKUSED_PERC${dbcol_rst} )"
else
    disk_row_3="${DGB_DATA_DISKUSED_HR}b of ${DGB_DATA_DISKTOTAL_HR}b ( $DGB_DATA_DISKUSED_PERC )"
fi
disk_row_4="${DGB_DATA_DISKFREE_HR}b free"

mem_row_1_2=" ║                ║   MEMORY USAGE ║  "
mem_row_3="${RAMUSED_HR}b of ${RAMTOTAL_HR}b"
mem_row_4="${RAMAVAIL_HR}b free"

swap_row_show="NO"
if [ "$SWAPTOTAL_HR" != "0B" ] && [ "$SWAPTOTAL_HR" != "" ]; then # only display the swap file status if there is one, and the current value is above 0B
    swap_row_show="YES"
    swap_row_1_2=" ║                ║     SWAP USAGE ║  "
    if [ "$SWAPUSED_HR" = "0B" ]; then # If swap used is 0B, drop the added b, used for Gb or Mb
        swap_row_3="${SWAPUSED_HR} of ${SWAPTOTAL_HR}b"
    else
        swap_row_3="${SWAPUSED_HR}b of ${SWAPTOTAL_HR}b"
    fi
    swap_row_4="${SWAPAVAIL_HR}b free"
fi

# Usage bars at the start of each row: all the same length, so they line up - the longest that fits on every row that
# has one (DISK, MEMORY, SWAP and CPU USAGE, and TEMPERATURE on a Raspberry Pi): 40 blocks, 25, 20, 10, or none.
temperature_bar_candidate="NO"
if [ "$temperature" != "" ] && [[ "$MODEL" == *"Raspberry Pi"* ]]; then temperature_bar_candidate="YES"; fi
usage_bar_len=0
for usage_bar_try in 40 25 20 10; do
    usage_bar_fits "$disk_row_1_2" "$disk_row_3" "$disk_row_4" "$usage_bar_try" || continue
    usage_bar_fits "$mem_row_1_2" "$mem_row_3" "$mem_row_4" "$usage_bar_try" || continue
    if [ "$swap_row_show" = "YES" ]; then
        usage_bar_fits "$swap_row_1_2" "$swap_row_3" "$swap_row_4" "$usage_bar_try" || continue
    fi
    usage_bar_fits " ║                ║      CPU USAGE ║  " "100%" "${cpu_cores:-0} cores" "$usage_bar_try" || continue
    if [ "$temperature_bar_candidate" = "YES" ]; then
        usage_bar_fits " ║                ║    TEMPERATURE ║  " "$TEMP_C °C     $TEMP_F °F" "" "$usage_bar_try" || continue
    fi
    usage_bar_len=$usage_bar_try
    break
done
usage_bars="NO"
[ "$usage_bar_len" -gt 0 ] && usage_bars="YES"
# The TEMPERATURE row gets a bar too on a Raspberry Pi (its slow-down point is known), if the other rows have theirs
temperature_bar_show="NO"
if [ "$usage_bars" = "YES" ] && [ "$temperature_bar_candidate" = "YES" ]; then
    temperature_bar_show="YES"
fi
if [ "$usage_bars" = "YES" ]; then
    usage_bar "$DGB_DATA_DISKUSED_PERC_CLEAN" "$usage_bar_len"; [ -n "$REPLY" ] && disk_row_3="$REPLY  $disk_row_3"
    usage_bar "$RAM_USED_PERC" "$usage_bar_len";                [ -n "$REPLY" ] && mem_row_3="$REPLY  $mem_row_3"
    usage_bar "$SWAP_USED_PERC" "$usage_bar_len";               [ -n "$REPLY" ] && swap_row_3="$REPLY  $swap_row_3"
fi

db_content_c1_c2_c3f_c4 "$disk_row_1_2" "$disk_row_3" "$disk_row_4"
echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"

db_content_c1_c2_c3f_c4 "$mem_row_1_2" "$mem_row_3" "$mem_row_4"
echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"

if [ "$swap_row_show" = "YES" ]; then
    db_content_c1_c2_c3f_c4 "$swap_row_1_2" "$swap_row_3" "$swap_row_4"
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
fi


# STATUS MONITOR DASHBOARD - SYSTEM - CPU USAGE

# Left: the total across all cores (with a bar, like the rows above). Right: the number of cores, and a small height
# block for each core showing how busy it is (red when a core is at 95% or more - flat out). If there isn't room for
# the height blocks, just the number of cores is shown.
# (The values are worked out every 2 seconds by a background job and read from its files - read is part of bash, so
# no program is started.)
average_cpu_usage=""; cpu_core_usages=""
[ -n "$avg_file" ] && read -r average_cpu_usage < "$avg_file" 2>/dev/null
[ -n "$cpu1_file" ] && read -r cpu_core_usages < "$cpu1_file" 2>/dev/null
[[ "$average_cpu_usage" =~ ^[0-9]+$ ]] || average_cpu_usage=0

cpu_leftcol=" ║                ║      CPU USAGE ║  "
if [ "$average_cpu_usage" -ge 80 ]; then
    cpu_col3="${dbcol_bred}${average_cpu_usage}%${dbcol_rst}"
else
    cpu_col3="${average_cpu_usage}%"
fi
if [ "$usage_bars" = "YES" ]; then
    usage_bar "$average_cpu_usage" "$usage_bar_len"
    [ -n "$REPLY" ] && cpu_col3="$REPLY  $cpu_col3"
fi

cpu_heights="▁▂▃▄▅▆▇█"
cpu_core_count=0; cpu_core_blocks=""; cpu_core_blocks_tight=""
for cpu_core_usage in $cpu_core_usages; do
    [[ "$cpu_core_usage" =~ ^[0-9]+$ ]] || continue
    cpu_core_count=$(( cpu_core_count + 1 ))
    cpu_level=$(( (cpu_core_usage * 7 + 50) / 100 ))
    [ "$cpu_level" -gt 7 ] && cpu_level=7
    if [ "$cpu_core_usage" -ge 95 ]; then
        cpu_core_block="${dbcol_bred}${cpu_heights:cpu_level:1}${dbcol_rst}"
    else
        cpu_core_block="${cpu_heights:cpu_level:1}"
    fi
    # Two versions: with a gap between the cores (preferred), and without (if the gaps don't fit)
    [ -n "$cpu_core_blocks" ] && cpu_core_blocks+=" "
    cpu_core_blocks+="$cpu_core_block"
    cpu_core_blocks_tight+="$cpu_core_block"
done
[ "$cpu_core_count" -eq 0 ] && cpu_core_count=${cpu_cores:-0}
if [ "$cpu_core_count" -eq 1 ]; then cpu_col4="1 core"; else cpu_col4="$cpu_core_count cores"; fi
if [ -n "$cpu_core_blocks" ]; then
    # Room for the height blocks (at least one space between the two columns)? Try with gaps, then without.
    dgnt_visible_length "$cpu_col3"; cpu_len3=$REPLY
    for cpu_try in "$cpu_core_blocks" "$cpu_core_blocks_tight"; do
        dgnt_visible_length "[ $cpu_col4 $cpu_try ]"; cpu_len4=$REPLY
        if [ $(( term_width - ${#cpu_leftcol} - right_border_width - cpu_len3 - cpu_len4 )) -ge 1 ]; then
            cpu_col4="$cpu_col4 $cpu_try"
            break
        fi
    done
fi

if [ "$cpu_core_count" -gt 0 ]; then
    db_content_c1_c2_c3f_c4 "$cpu_leftcol" "$cpu_col3" "$cpu_col4"
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
fi


# STATUS MONITOR DASHBOARD - SYSTEM - TEMPERATURE

if [ "$temperature" != "" ]; then
    col_1_2_text=" ║                ║    TEMPERATURE ║  "
    # With a temperature bar in front, the warning has less room
    temp_bar_text=""; temp_bar_width=0
    if [ "$temperature_bar_show" = "YES" ]; then
        temperature_bar "$TEMP_C" "$usage_bar_len"
        if [ -n "$REPLY" ]; then temp_bar_text="$REPLY  "; temp_bar_width=$(( usage_bar_len + 2 )); fi
    fi
    col3_text="${temp_bar_text}$TEMP_C °C     $TEMP_F °F"
    # On a Raspberry Pi, say if it is too hot and slowing itself down (now in red, earlier in yellow)
    if [ "$PI_HEAT" = "now" ]; then
        col3_text="${temp_bar_text}${dbcol_bred}$TEMP_C °C     $TEMP_F °F     $(pi_fit_col3 "$col_1_2_text" $(( 21 + temp_bar_width )) "Too hot: slowing down" "Too hot!")${dbcol_rst}"
    elif [ "$PI_HEAT" = "earlier" ]; then
        col3_text="${temp_bar_text}$TEMP_C °C     $TEMP_F °F     ${dbcol_bylw}$(pi_fit_col3 "$col_1_2_text" $(( 21 + temp_bar_width )) "Got too hot earlier" "Too hot earlier")${dbcol_rst}"
    fi
    db_content_c1_c2_c3f "$col_1_2_text" "$col3_text"
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
fi

# STATUS MONITOR DASHBOARD - SYSTEM - POWER (Raspberry Pi only, and only when there is a problem)

if [ "${PI_POWER:-ok}" != "ok" ] || [ "${PI_USB:-ok}" != "ok" ]; then
    col_1_2_text=" ║                ║          POWER ║  "
    if [ "$PI_POWER" = "now" ]; then
        col3_text="${dbcol_bred}$(pi_fit_col3 "$col_1_2_text" 0 "Under-voltage now: use the official power supply" "Under-voltage now!")${dbcol_rst}"
    elif [ "$PI_POWER" = "earlier" ]; then
        col3_text="${dbcol_bylw}$(pi_fit_col3 "$col_1_2_text" 0 "Under-voltage since start: use the official power supply" "Under-voltage since start")${dbcol_rst}"
    else
        col3_text="${dbcol_bylw}$(pi_fit_col3 "$col_1_2_text" 0 "USB power limited: use the official 27W power supply" "USB power limited")${dbcol_rst}"
    fi
    db_content_c1_c2_c3f "$col_1_2_text" "$col3_text"
    echo "$sm_row_04" # "║" " " "╠" "═" "╬" "═" "╣"
fi

# STATUS MONITOR DASHBOARD - SYSTEM - CLOCK
col_1_2_text=" ║                ║   SYSTEM CLOCK ║  "
col3_text="$TIME_NOW"
db_content_c1_c2_c3f "$col_1_2_text" "$col3_text"

echo "$sm_row_05" # "╚" "═" "╩" "═" "╩" "═" "╝"

# Print empty line
printf "%${term_width}s\n"


# STATUS MONITOR DASHBOARD - DIGIFACT

# Display a random DigiFact
if [ "$DGB_STATUS" = "running" ] && [ "$DGB_DUAL_NODE" = "NO" ] && [ "${DGB_CONNECTIONS:-0}" -ge 9 ]; then
    display_digifact_termwidth
elif [ "$DGB_STATUS" = "running" ] && [ "$DGB2_STATUS" = "running" ] && [ "$DGB_DUAL_NODE" = "YES" ] && [ "${DGB_CONNECTIONS:-0}" -ge 9 ] && [ "${DGB2_CONNECTIONS:-0}" -ge 9 ]; then
    display_digifact_termwidth
fi

if { [ "$DGB_STATUS" = "not_detected" ] || [ "$DGB_STATUS" = "stopped" ]; } && [ "$DGB_DUAL_NODE" = "NO" ]; then
    display_digifact_termwidth
elif { [ "$DGB_STATUS" = "not_detected" ] || [ "$DGB_STATUS" = "stopped" ]; } && [ "$DGB_DUAL_NODE" = "YES" ] && { [ "$DGB2_STATUS" = "not_detected" ] || [ "$DGB2_STATUS" = "stopped" ]; }; then
    display_digifact_termwidth
fi

# Print empty line
printf "%${term_width}s\n"


##########################################



# STATUS MONITOR DASHBOARD - QUIT MESSAGE

if [ "$port_test_offer" = "YES" ]; then
    echo "$quit_messsage_with_port_test"
else
    echo "$quit_message"
fi

#####################################
# Display TROUBLESHOOTING variables #
#####################################

if [ "$VERBOSE_MODE" = true ]; then

    TIME_DIF_10SEC_COUNTDOWN=$((10-$TIME_DIF_10SEC))
    TIME_DIF_1MIN_COUNTDOWN=$((60-$TIME_DIF_1MIN))
    TIME_DIF_15MIN_COUNTDOWN=$((900-$TIME_DIF_15MIN))
    TIME_DIF_1DAY_COUNTDOWN=$((86400-$TIME_DIF_1DAY))

    printf "%${term_width}s\n"
    printf "          ========= ${txtbylw}Troubleshooting (Verbose Mode)${txtrst} ========="  && tput el && printf "\\n" 
    printf "%${term_width}s\n"
    printf "                Terminal Width: $term_width" && tput el && printf "\\n" 
    printf "                  Loop Counter: $loopcounter" && tput el && printf "\\n" 
    printf "                      Autoquit: $auto_quit_current_elapsed seconds of $auto_quit_seconds" && tput el && printf "\\n" 
    printf "%${term_width}s\n"
    printf "                    DGB_STATUS: $DGB_STATUS ($DGB_NETWORK_CURRENT)" && tput el && printf "\\n" 
    printf "%${term_width}s\n"
    printf "                   DGB2_STATUS: $DGB2_STATUS" && tput el && printf "\\n" 
    printf "%${term_width}s\n"
    printf "                DGB_PRERELEASE: $DGB_PRERELEASE" && tput el && printf "\\n" 
    printf "                 DGB_VER_LOCAL: $DGB_VER_LOCAL" && tput el && printf "\\n" 
    printf "%${term_width}s\n"
    printf "               DGB_VER_RELEASE: $DGB_VER_RELEASE" && tput el && printf "\\n" 
    printf "            DGB_VER_PRERELEASE: $DGB_VER_PRERELEASE" && tput el && printf "\\n" 
    printf "                DGB_VER_GITHUB: $DGB_VER_GITHUB" && tput el && printf "\\n" 
    printf "             dgb_update_status: $dgb_update_status" && tput el && printf "\\n" 
    printf "          DGB_UPDATE_AVAILABLE: $DGB_UPDATE_AVAILABLE" && tput el && printf "\\n" 
    printf "%${term_width}s\n"
    printf "                    DGA_STATUS: $DGA_STATUS" && tput el && printf "\\n" 
    printf "%${term_width}s\n"
#    printf "                TIME_DIF_10SEC: $TIME_DIF_10SEC_COUNTDOWN\\n"
#    printf "                 TIME_DIF_1MIN: $TIME_DIF_1MIN_COUNTDOWN\\n"
#    printf "                TIME_DIF_15MIN: $TIME_DIF_15MIN_COUNTDOWN\\n"
#    printf "                 TIME_DIF_1DAY: $TIME_DIF_1DAY_COUNTDOWN\\n"
#    printf "\\n"
#    printf "                 DGB_ERROR_MSG: $DGB_ERROR_MSG\\n"
    printf "%${term_width}s\n"
#    printf "             DGB_MEMPOOL_QUERY: $DGB_MEMPOOL_QUERY\\n"
   printf "    SM_DISPLAY_MAINNET_MEMPOOL: $SM_DISPLAY_MAINNET_MEMPOOL" && tput el && printf "\\n"
   printf "    SM_DISPLAY_TESTNET_MEMPOOL: $SM_DISPLAY_TESTNET_MEMPOOL" && tput el && printf "\\n"
   printf "   DGB_MEMPOOL_DISPLAY_COUNTER: $DGB_MEMPOOL_DISPLAY_COUNTER" && tput el && printf "\\n"
   printf "  DGB2_MEMPOOL_DISPLAY_COUNTER: $DGB2_MEMPOOL_DISPLAY_COUNTER" && tput el && printf "\\n"
   printf "  DGB_MEMPOOL_DISPLAY_COUNTER_START: $DGB_MEMPOOL_DISPLAY_COUNTER_START" && tput el && printf "\\n"
   printf " DGB2_MEMPOOL_DISPLAY_COUNTER_START: $DGB2_MEMPOOL_DISPLAY_COUNTER_START" && tput el && printf "\\n"

   printf "    SM_MEMPOOL_DISPLAY_TIMEOUT: $SM_MEMPOOL_DISPLAY_TIMEOUT" && tput el && printf "\\n"
    printf "%${term_width}s\n"
   printf "            DGB_MEMPOOL_LOADED: $DGB_MEMPOOL_LOADED" && tput el && printf "\\n"
   printf "              DGB_MEMPOOL_TXES: $DGB_MEMPOOL_TXES" && tput el && printf "\\n"
   printf "             DGB_MEMPOOL_BYTES: $DGB_MEMPOOL_BYTES" && tput el && printf "\\n"
   printf "          DGB_MEMPOOL_TOTALFEE: $DGB_MEMPOOL_TOTALFEE" && tput el && printf "\\n"
    printf "%${term_width}s\n"
#    printf "             DGB2_MEMPOOL_QUERY: $DGB2_MEMPOOL_QUERY\\n"
   printf "            DGB2_MEMPOOL_LOADED: $DGB2_MEMPOOL_LOADED" && tput el && printf "\\n"
   printf "              DGB2_MEMPOOL_TXES: $DGB2_MEMPOOL_TXES" && tput el && printf "\\n"
   printf "             DGB2_MEMPOOL_BYTES: $DGB2_MEMPOOL_BYTES" && tput el && printf "\\n"
   printf "          DGB2_MEMPOOL_TOTALFEE: $DGB2_MEMPOOL_TOTALFEE" && tput el && printf "\\n"
   printf "%${term_width}s\n"
    printf "       DGB_TROUBLESHOOTING_MSG: $DGB_TROUBLESHOOTING_MSG" && tput el && printf "\\n" 
    printf "%${term_width}s\n"
    printf "        DGB_BLOCKSYNC_PROGRESS: $DGB_BLOCKSYNC_PROGRESS" && tput el && printf "\\n" 
    printf "       DGB2_BLOCKSYNC_PROGRESS: $DGB2_BLOCKSYNC_PROGRESS" && tput el && printf "\\n" 
    printf "%${term_width}s\n"
    printf "           ==================================================" && tput el && printf "\\n\\n"
fi

tput ed

) # END OF THE DASHBOARD BUFFER

if [ "$STARTUP_LOOP" = true ]; then

    printf "%b Startup Loop Completed.\\n" "${INFO}"

    printf "\\n"

    # Log date of this Dashboard run to diginode.settings
    str="Logging date of this run to diginode.settings file..."
    printf "%b %s" "${INFO}" "${str}"
    sed -i -e "/^DGNT_MONITOR_LAST_RUN=/s|.*|DGNT_MONITOR_LAST_RUN=\"$(date)\"|" $DGNT_SETTINGS_FILE
    printf "%b%b %s Done!\\n" "${OVER}" "${TICK}" "${str}"
    printf "\\n"

    if [ "$STARTWAIT" = "yes" ]; then
        echo "               < Wait for 5 seconds >"
        sleep 5
    else 
        echo "               < Wait for 3 seconds >"
        sleep 3
    fi

    tput smcup
#   tput civis

    # Hide the cursor.
    printf '\e[?25l'

    # Disabling line wrapping.
    printf '\e[?7l'

    # Hide user input
    stty -echo

    STARTUP_LOOP=false

fi

# Wait until the next whole second before showing the frame, listening for a key press meanwhile, so every frame
# appears exactly a second after the last one - however much work this refresh had to do (every 10 seconds and every
# minute there is more). A key press stops the wait: this frame is shown at once, and so is the next one, which
# shows what the key changed. If this refresh took a second or more, the frame is shown straight away.
# (Without EPOCHREALTIME, i.e. bash older than 5, the frame is shown at once and it waits 0.1 seconds as before.)
input=""
if [ "$STARTUP_LOOP" != true ] && [ "$dash_show_now" != "YES" ] && [ -n "$dash_shown_at" ] && [ -n "$EPOCHREALTIME" ]; then
    # Wait until the second the clock in this frame shows (dash_shown_at, worked out at the start of the loop)
    loop_now_us=${EPOCHREALTIME//[.,]/}
    loop_wait_us=$(( dash_shown_at * 1000000 - loop_now_us ))
    if [ "$loop_wait_us" -gt 0 ]; then
        if [ "$loop_wait_us" -ge 1000000 ]; then
            loop_wait="1"
        else
            printf -v loop_wait '0.%06d' "$loop_wait_us"
        fi
        read -t "$loop_wait" -s -n 1 input
    fi
fi
dash_show_now="NO"

# end output double buffer (if a key was pressed during the wait, this frame is skipped: the next one, shown straight
# away, shows what the key changed)
if [ "$terminal_resized" = "no" ] && [ -z "$input" ]; then
    change_tip="yes"
    # Synchronized output: the terminal holds the frame until it has all of it, then shows it at once, so it is never
    # seen half drawn (iTerm2, Windows Terminal, kitty, Ghostty, WezTerm, Alacritty...). Terminals without it ignore
    # the two codes. Sent as one write with the frame.
    printf '\e[?2026h%s\n\e[?2026l' "$output"
    dash_last_shown=$dash_shown_at
fi

# Display the quit message on exit
trap quit_message EXIT

# Check for a key press, if there wasn't one during the wait
if [ -z "$input" ]; then
    if [ -n "$EPOCHREALTIME" ]; then
        read -t 0.01 -s -n 1 input
    else
        read -t 0.1 -s -n 1 input
    fi
fi

# A key was pressed: show the next frame straight away, so the change shows at once (and the clock carries on from
# the frame on screen)
if [ -n "$input" ]; then
    dash_show_now="YES"
fi

    # N: show or hide the network section (IP and onion addresses), e.g. before taking a screenshot to share
    if [ "$input" = "n" ] || [ "$input" = "N" ]; then
        if [ "$SM_HIDE_NETWORK" = "YES" ]; then
            SM_HIDE_NETWORK="NO"
        else
            SM_HIDE_NETWORK="YES"
        fi
        # The footer says "show" or "hide", so rebuild it
        generate_quit_message="yes"
        generate_quit_message_with_porttest="yes"
        input=""
    fi

    # W: show or hide the WALLET BALANCE row(s), e.g. before taking a screenshot to share (only while there is one)
    if { [ "$input" = "w" ] || [ "$input" = "W" ]; } && [ "$wallet_row_available" = "YES" ]; then
        if [ "$SM_HIDE_BALANCE" = "YES" ]; then
            SM_HIDE_BALANCE="NO"
        else
            SM_HIDE_BALANCE="YES"
        fi
        # The footer says "show" or "hide", so rebuild it
        generate_quit_message="yes"
        generate_quit_message_with_porttest="yes"
        input=""
    fi

    case "$input" in
        "P"|"p")
            if [ "$port_test_offer" = "YES" ]; then
                # Every test has already passed: test every running node again (the port test skips a port that has
                # passed, so mark them as due)
                if [ "$port_test_due" != "YES" ]; then
                    if [ "$DGB_STATUS" = "running" ] && [ "$DGB_NETWORK_CURRENT" = "MAINNET" ]; then DGB_MAINNET_PORT_TEST_ENABLED="YES"; fi
                    if [ "$DGB_STATUS" = "running" ] && [ "$DGB_NETWORK_CURRENT" = "TESTNET" ]; then DGB_TESTNET_PORT_TEST_ENABLED="YES"; fi
                    if [ "$DGB_DUAL_NODE" = "YES" ] && [ "$DGB2_STATUS" = "running" ]; then DGB_TESTNET_PORT_TEST_ENABLED="YES"; fi
                fi
                echo "Running Port test..."
                loopcounter=0
                auto_quit_counter=$(date +%s)
                port_test
            fi
            ;;
        "Q"|"q")
            echo "Exiting..."
            exit
            ;;
    esac

# Any key press resets the auto_quit_counter
if [ "${#input}" != 0 ]; then
    loopcounter=0
    auto_quit_counter=$(date +%s)
fi

done

}


# Fireworks over the port test results when every port test passes (from the P key): bursts of colour pop at random
# places across the window, a few at a time, into rings of sparks that spread, fall and fade, while confetti drifts
# down from the top. About 5 seconds (at most 100 frames); any key stops it.
# $1 = the port tester's output (recorded while it ran): every frame redraws it in place, line by line, then draws
# the sparks on top, so the results stay readable and nothing blanks between frames. Positions and speeds are in
# hundredths of a cell, so it is all whole-number bash arithmetic (no bc, no subshells per frame). A terminal cell is
# about twice as tall as it is wide, so sideways speeds are doubled to make the bursts round. Skipped in a small
# window, or when UI_FIREWORKS is NO in diginode.settings.
dgnt_fireworks() {
    [ "$UI_FIREWORKS" = "NO" ] && return
    local cols=${COLUMNS:-0} rows=${LINES:-0}
    cols=$(tput cols 2>/dev/null || echo "$cols"); rows=$(tput lines 2>/dev/null || echo "$rows")
    if [ "${cols:-0}" -lt 50 ] || [ "${rows:-0}" -lt 18 ]; then return; fi

    # The results as they are on screen: what follows the port tester's clear, only the lines that fit (as when the
    # output scrolled), each line cleared to its end so last frame's sparks go
    local bg=$1 line
    bg=${bg##*$'\e[2J'}
    bg=${bg##*$'\e[3J'}
    local -a bglines=()
    mapfile -t bglines <<< "$bg"
    [ ${#bglines[@]} -gt $(( rows - 1 )) ] && bglines=("${bglines[@]: -$(( rows - 1 ))}")
    bg=$'\e[H'
    for line in "${bglines[@]}"; do bg+="${line}"$'\e[0m\e[K\n'; done
    bg+=$'\e[J'

    # 16 directions round a circle (cos and sin x 100)
    local -a cosv=(100 92 71 38 0 -38 -71 -92 -100 -92 -71 -38 0 38 71 92)
    local -a sinv=(0 38 71 92 100 92 71 38 0 -38 -71 -92 -100 -92 -71 -38)
    local -a palette=(91 92 93 94 95 96)
    local -a confetti=("'" ',' '`' '*' '+' '.')

    # Bursts: column, row, colour, the frame it pops. One per 20 columns, 4 to 8, spread across the window in a random
    # order, in the top two thirds, a few frames apart.
    local nb=$(( cols / 20 )); [ $nb -lt 4 ] && nb=4; [ $nb -gt 8 ] && nb=8
    local -a bx=() by=() bc=() bt=() slots=()
    local i j k s x y
    for (( i=0; i<nb; i++ )); do slots+=("$i"); done
    for (( i=nb-1; i>0; i-- )); do j=$(( RANDOM % (i+1) )); k=${slots[i]}; slots[i]=${slots[j]}; slots[j]=$k; done
    local c0=$(( RANDOM % 6 )) lastburst=0
    for (( i=0; i<nb; i++ )); do
        bx[i]=$(( (slots[i] * 2 + 1) * cols / (nb * 2) + RANDOM % 7 - 3 ))
        by[i]=$(( rows / 8 + RANDOM % (rows / 2 + 1) ))
        bc[i]=${palette[(c0 + i) % 6]}
        bt[i]=$(( i * 6 + RANDOM % 4 ))
        [ ${bt[i]} -gt $lastburst ] && lastburst=${bt[i]}
    done

    # Sparks and confetti: x, y, speeds (all x100), frames left to live, colour, and the confetti's character (empty
    # for a spark)
    local -a px=() py=() vx=() vy=() pl=() pc=() pch=()
    local np=0 first=0 spawn=$(( cols / 100 + 1 ))

    local frame=0 maxframes=100 now ch col row live key
    printf '\e[?25l'
    while [ $frame -lt $maxframes ]; do
        now=""

        # Bursts: a white flash, then two rings of sparks (an outer one in the burst's colour, an inner white one)
        for (( i=0; i<nb; i++ )); do
            [ ${bt[i]} -eq $frame ] || continue
            x=$(( (bx[i] - 1) * 100 + 50 )); y=$(( (by[i] - 1) * 100 + 50 ))
            now+="\e[${by[i]};${bx[i]}H\e[1;97m*"
            for (( k=0; k<16; k++ )); do
                px[np]=$x; py[np]=$y
                s=$(( 85 + RANDOM % 30 )); vx[np]=$(( cosv[k] * 125 * s / 10000 )); vy[np]=$(( sinv[k] * 62 * s / 10000 ))
                pl[np]=$(( 24 + RANDOM % 8 )); pc[np]=${bc[i]}; pch[np]=""; np=$(( np + 1 ))
                px[np]=$x; py[np]=$y
                s=$(( 80 + RANDOM % 40 )); vx[np]=$(( cosv[k] * 70 * s / 10000 )); vy[np]=$(( sinv[k] * 35 * s / 10000 ))
                pl[np]=$(( 18 + RANDOM % 8 )); pc[np]=97; pch[np]=""; np=$(( np + 1 ))
            done
        done

        # Confetti from the top (every other frame) for the first 2 seconds or so, in every colour
        if [ $frame -ge 2 ] && [ $frame -le 36 ] && [ $(( frame % 2 )) -eq 0 ]; then
            for (( k=0; k<spawn; k++ )); do
                px[np]=$(( RANDOM % cols * 100 )); py[np]=0
                vx[np]=$(( RANDOM % 41 - 20 )); vy[np]=$(( 60 + RANDOM % 40 ))
                pl[np]=$(( 22 + RANDOM % 16 )); pc[np]=${palette[RANDOM % 6]}; pch[np]=${confetti[RANDOM % 6]}; np=$(( np + 1 ))
            done
        fi

        # Move everything. Sparks slow down, fall and fade from * to + to · to .; confetti drifts down, swaying, and fades
        # out on the way.
        # (Sparks and confetti that have gone are skipped: "first" is the oldest one still going.)
        live=0
        while (( first < np && pl[first] == 0 )); do (( first++ )); done
        for (( k=first; k<np; k++ )); do
            (( pl[k] != 0 )) || continue
            (( px[k] += vx[k], py[k] += vy[k], pl[k]-- ))
            if [ -n "${pch[k]}" ]; then
                (( vx[k] += RANDOM % 11 - 5, vx[k] > 30 ? vx[k] = 30 : 0, vx[k] < -30 ? vx[k] = -30 : 0 ))
            else
                (( vx[k] = vx[k] * 90 / 100, vy[k] = vy[k] * 90 / 100 + 4 ))
            fi
            live=1
            (( col = px[k] / 100 + 1, row = py[k] / 100 + 1 ))
            (( col < 1 || col > cols || row < 1 || row >= rows )) && continue
            if [ -n "${pch[k]}" ]; then
                if   (( pl[k] > 14 )); then ch="\e[1;${pc[k]}m${pch[k]}"
                elif (( pl[k] > 6 ));  then ch="\e[0;${pc[k]}m${pch[k]}"
                else ch="\e[2;${pc[k]}m${pch[k]}"
                fi
            elif (( pl[k] > 16 )); then ch="\e[1;${pc[k]}m*"
            elif (( pl[k] > 9 ));    then ch="\e[0;${pc[k]}m+"
            elif (( pl[k] > 4 ));    then ch="\e[0;${pc[k]}m·"
            else ch="\e[2;${pc[k]}m."
            fi
            now+="\e[${row};${col}H${ch}"
        done

        # The results, then this frame's sparks and confetti on top
        printf '\e[?2026h%s%b\e[0m\e[?2026l' "$bg" "$now"

        frame=$(( frame + 1 ))
        # Stop once every burst has popped, the confetti has stopped and everything has faded or fallen
        if [ $frame -gt $lastburst ] && [ $frame -gt 36 ] && [ $live -eq 0 ]; then break; fi
        if read -t 0.05 -n 1 -s -r key; then break; fi
    done
    # Leave the results as they were
    printf '\e[?2026h%s\e[?2026l' "$bg"
}

# True when this port test found every DigiByte node's port open: at least one passed just now, none failed or hit an
# error, and no node still has a test waiting (e.g. one that was skipped because it was still starting up)
dgnt_ports_all_open() {
    local s any=no
    for s in "$DGB_MAINNET_PORT_FWD_STATUS" "$DGB_TESTNET_PORT_FWD_STATUS" "$IPFS_PORT_FWD_STATUS_NOW"; do
        case "$s" in
            OPEN) any=yes;;
            "") ;;
            *) return 1;;
        esac
    done
    [ "$any" = "yes" ] || return 1
    if [ -n "$DGB_MAINNET_STATUS" ] && [ "$DGB_MAINNET_PORT_TEST_ENABLED" = "YES" ]; then return 1; fi
    if [ -n "$DGB_TESTNET_STATUS" ] && [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "YES" ]; then return 1; fi
    return 0
}

# This will run the port test
port_test() {

# Record what the port tester shows, so fireworks can be drawn over the results if every port is open
port_test_log=$(mktemp 2>/dev/null)
if [ -n "$port_test_log" ]; then
    exec 5>&1
    exec > >(tee "$port_test_log")
fi

clear -x

# scrape digibyte.conf
scrape_digibyte_conf

# query for digibyte network
query_digibyte_chain

# query for digibyte listening port
query_digibyte_port

echo -e "${txtbld}"
echo -e "            ____   _         _   _   __            __     "             
echo -e "           / __ \ (_)____ _ (_) / | / /____   ____/ /___   ${txtrst}╔════════╗${txtbld}"
echo -e "          / / / // // __ '// / /  |/ // __ \ / __  // _ \  ${txtrst}║  PORT  ║${txtbld}"
echo -e "         / /_/ // // /_/ // / / /|  // /_/ // /_/ //  __/  ${txtrst}║ TESTER ║${txtbld}"
echo -e "        /_____//_/ \__, //_/ /_/ |_/ \____/ \__,_/ \___/   ${txtrst}╚════════╝${txtbld}"
echo -e "                   /____/                                  ${txtrst}"                         
echo "" 
printf "  ╔════════════════════════════════════════════════════════════════════════════╗\\n"
printf "  ║                     ABOUT PORT FORWARDING                                  ║\\n"
printf "  ╠════════════════════════════════════════════════════════════════════════════╣\\n"
printf "  ║ For your DigiNode to work correctly you need to open the following ports   ║\\n"
printf "  ║ on your router so that other nodes on the Internet can find it:            ║\\n"
printf "  ╠═══════════════════════════════╦════════════════════════════════════════════╣\\n"
printf "  ║ SOFTWARE                      ║ PORT                                       ║\\n"
if [ "$DGB_STATUS" = "running" ] || [ "$DGB_STATUS" = "startingup" ] || [ "$DGB_STATUS" = "stopped" ]; then
printf "  ╠═══════════════════════════════╬════════════════════════════════════════════╣\\n"
printf "  ║ DigiByte $DGB_NETWORK_CURRENT Node         ║ $DGB_LISTEN_PORT                                      ║\\n"
fi
if [ "$DGB2_STATUS" = "running" ] || [ "$DGB2_STATUS" = "startingup" ] || [ "$DGB2_STATUS" = "stopped" ]; then
printf "  ╠═══════════════════════════════╬════════════════════════════════════════════╣\\n"
printf "  ║ DigiByte TESTNET Node         ║ $DGB2_LISTEN_PORT                                      ║\\n"
fi
if [ "$DGA_STATUS" = "running" ]; then
printf "  ╠═══════════════════════════════╬════════════════════════════════════════════╣\\n"
printf "  ║ IPFS                          ║ " && printf "%-40s %-3s\n" "$IPFS_PORT_NUMBER" "  ║"
fi
printf "  ╠═══════════════════════════════╩════════════════════════════════════════════╣\\n"
printf "  ║ For help: " && printf "%-62s %-3s\n" "$DGBH_URL_PORTFWD" "  ║"
printf "  ╚════════════════════════════════════════════════════════════════════════════╝\\n"
echo ""

echo "                         Running Port Tests..."

# The port numbers: set here because the messages for a skipped test use them too
if [ "$DGB_NETWORK_CURRENT" = "TESTNET" ]; then
    DGB_TESTNET_LISTEN_PORT=$DGB_LISTEN_PORT
else
    DGB_MAINNET_LISTEN_PORT=$DGB_LISTEN_PORT
fi
if [ "$DGB_DUAL_NODE" = "YES" ] && [ "$DGB2_LISTEN_PORT" != "" ]; then
    DGB_TESTNET_LISTEN_PORT=$DGB2_LISTEN_PORT
fi
echo ""

PORT_TEST_DATE=$(date +%s)


# Setup DigiByte port test cammands


# Reset DigiByte mainnet node port test variables
IPFS_PORT_FWD_STATUS_NOW=""
DGB_MAINNET_PORT_TEST_QUERY_CMD=""
DGB_MAINNET_PORT_FWD_STATUS=""
DGB_MAINNET_PORT_TEST_ID=""
DGB_MAINNET_PORT_TEST_TIME=""
DGB_MAINNET_PORT_TEST_NETWORK=""
DGB_MAINNET_PORT_TEST_PORTSTATUS=""
DGB_MAINNET_PORT_TEST_USERAGENT=""
DGB_MAINNET_PORT_TEST_PROTOCOL_VER=""
DGB_MAINNET_PORT_TEST_BLOCKCOUNT=""
DGB_MAINNET_PORT_TEST_ISP=""
DGB_MAINNET_PORT_TEST_LOCATION=""
DGB_MAINNET_PORT_TEST_CACHED=""
DGB_MAINNET_PORT_TEST_MESSAGE=""

# Reset DigiByte testnet node port test variables
DGB_TESTNET_PORT_TEST_QUERY_CMD=""
DGB_TESTNET_PORT_FWD_STATUS=""
DGB_TESTNET_PORT_TEST_ID=""
DGB_TESTNET_PORT_TEST_TIME=""
DGB_TESTNET_PORT_TEST_NETWORK=""
DGB_TESTNET_PORT_TEST_PORTSTATUS=""
DGB_TESTNET_PORT_TEST_USERAGENT=""
DGB_TESTNET_PORT_TEST_PROTOCOL_VER=""
DGB_TESTNET_PORT_TEST_BLOCKCOUNT=""
DGB_TESTNET_PORT_TEST_ISP=""
DGB_TESTNET_PORT_TEST_LOCATION=""
DGB_TESTNET_PORT_TEST_CACHED=""
DGB_TESTNET_PORT_TEST_MESSAGE=""

# Reset other port test variables
display_port_test_credentials=""
display_port_forward_instructions=""

# Example Port Test URL: porttest.diginode.tools?network=mainnet&ip=123.123.123.123&port=12024&node_uid=xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
# Example Query: curl --max-time 4 -sfL GET "https://porttest.diginode.tools?network=mainnet&ip=123.123.123.123&port=12024" 2>/dev/null

# Old Example Port Test URL: https://digibyteseed.com/api/node/?ip=123.123.123.123&port=12024&portscan=yes
# Old Example Query: curl --max-time 4 -sfL GET "https://digibyteseed.com/api/node/?ip=172.105.162.72&port=12024&portscan=yes" 2>/dev/null

DGB_PORT_TEST_URL="https://porttest.diginode.tools"

# Setup DigiByte Port Test Query
DGB_PORT_TEST_QUERY_CMD_1="curl --max-time 20 -sfL GET \""
DGB_PORT_TEST_QUERY_CMD_2=$DGB_PORT_TEST_URL
DGB_PORT_TEST_QUERY_CMD_3="?ip="

DGB_PORT_TEST_QUERY_CMD_5="&port="

DGB_PORT_TEST_QUERY_CMD_7="&network="

DGB_PORT_TEST_QUERY_CMD_9="&node_uid=$NODE_UID\" 2>/dev/null"

# Calculate DigiByte MAINNET query
if [ "$DGB_NETWORK_CURRENT" = "MAINNET" ]  && [ "$DGB_MAINNET_PORT_TEST_ENABLED" = "YES" ] && [ "$DGB_LISTEN_PORT" != "" ]; then
    # Calulate which address is in use
    if [ "$DGB_TOR" = "on" ]; then
        DGB_MAINNET_PORT_TEST_ADDRESS=$DGB_ONION_ADDRESS
    elif [ "$IP4_EXTERNAL" != "" ]; then
        DGB_MAINNET_PORT_TEST_ADDRESS=$IP4_EXTERNAL
    else
        DGB_MAINNET_PORT_TEST_ADDRESS=$IP6_EXTERNAL
    fi
    DGB_PORT_TEST_QUERY_CMD_6_MAINNET=$DGB_LISTEN_PORT
    DGB_PORT_TEST_QUERY_CMD_8_MAINNET="mainnet"

    if [ "$DGB_MAINNET_PORT_TEST_ADDRESS" != "" ]; then
        DGB_MAINNET_PORT_TEST_QUERY_CMD="${DGB_PORT_TEST_QUERY_CMD_1}${DGB_PORT_TEST_QUERY_CMD_2}${DGB_PORT_TEST_QUERY_CMD_3}${DGB_MAINNET_PORT_TEST_ADDRESS}${DGB_PORT_TEST_QUERY_CMD_5}${DGB_PORT_TEST_QUERY_CMD_6_MAINNET}${DGB_PORT_TEST_QUERY_CMD_7}${DGB_PORT_TEST_QUERY_CMD_8_MAINNET}${DGB_PORT_TEST_QUERY_CMD_9}"
    else
        DGB_MAINNET_PORT_TEST_QUERY_CMD="${DGB_PORT_TEST_QUERY_CMD_1}${DGB_PORT_TEST_QUERY_CMD_2}?port=${DGB_PORT_TEST_QUERY_CMD_6_MAINNET}${DGB_PORT_TEST_QUERY_CMD_7}${DGB_PORT_TEST_QUERY_CMD_8_MAINNET}${DGB_PORT_TEST_QUERY_CMD_9}"
    fi

    DGB_MAINNET_LISTEN_PORT=$DGB_LISTEN_PORT
    DGB_MAINNET_CONNECTIONS=$DGB_CONNECTIONS
    DGB_MAINNET_STATUS=$DGB_STATUS
    if [ "$DGB_STATUS" = "running" ]; then
        DO_MAINNET_PORT_TEST="YES"
    fi

fi

# Calculate DigiByte TESTNET query (primary node)
if [ "$DGB_NETWORK_CURRENT" = "TESTNET" ] && [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "YES" ] && [ "$DGB_LISTEN_PORT" != "" ]; then
    # Calulate which address is in use
    if [ "$DGB_TOR" = "on" ]; then
        DGB_TESTNET_PORT_TEST_ADDRESS=$DGB_ONION_ADDRESS
    elif [ "$IP4_EXTERNAL" != "" ]; then
        DGB_TESTNET_PORT_TEST_ADDRESS=$IP4_EXTERNAL
    else
        DGB_TESTNET_PORT_TEST_ADDRESS=$IP6_EXTERNAL
    fi
    DGB_PORT_TEST_QUERY_CMD_6_TESTNET=$DGB_LISTEN_PORT
    DGB_PORT_TEST_QUERY_CMD_8_TESTNET="testnet"

    if [ "$DGB_TESTNET_PORT_TEST_ADDRESS" != "" ]; then
        DGB_TESTNET_PORT_TEST_QUERY_CMD="${DGB_PORT_TEST_QUERY_CMD_1}${DGB_PORT_TEST_QUERY_CMD_2}${DGB_PORT_TEST_QUERY_CMD_3}${DGB_TESTNET_PORT_TEST_ADDRESS}${DGB_PORT_TEST_QUERY_CMD_5}${DGB_PORT_TEST_QUERY_CMD_6_TESTNET}${DGB_PORT_TEST_QUERY_CMD_7}${DGB_PORT_TEST_QUERY_CMD_8_TESTNET}${DGB_PORT_TEST_QUERY_CMD_9}"
    else
        DGB_TESTNET_PORT_TEST_QUERY_CMD="${DGB_PORT_TEST_QUERY_CMD_1}${DGB_PORT_TEST_QUERY_CMD_2}?port=${DGB_PORT_TEST_QUERY_CMD_6_TESTNET}${DGB_PORT_TEST_QUERY_CMD_7}${DGB_PORT_TEST_QUERY_CMD_8_TESTNET}${DGB_PORT_TEST_QUERY_CMD_9}"
    fi

    DGB_TESTNET_LISTEN_PORT=$DGB_LISTEN_PORT
    DGB_TESTNET_CONNECTIONS=$DGB_CONNECTIONS
    DGB_TESTNET_STATUS=$DGB_STATUS
    if [ "$DGB_STATUS" = "running" ]; then
        DO_TESTNET_PORT_TEST="YES"
    fi
fi

# Calculate DigiByte TESTNET query (secondary node)
if [ "$DGB_DUAL_NODE" = "YES" ] && [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "YES" ] && [ "$DGB2_LISTEN_PORT" != "" ]; then
    # Calulate which address is in use
    if [ "$DGB2_TOR" = "on" ]; then
        DGB_TESTNET_PORT_TEST_ADDRESS=$DGB2_ONION_ADDRESS
    elif [ "$IP4_EXTERNAL" != "" ]; then
        DGB_TESTNET_PORT_TEST_ADDRESS=$IP4_EXTERNAL
    else
        DGB_TESTNET_PORT_TEST_ADDRESS=$IP6_EXTERNAL
    fi
    DGB_PORT_TEST_QUERY_CMD_6_TESTNET=$DGB2_LISTEN_PORT
    DGB_PORT_TEST_QUERY_CMD_8_TESTNET="testnet"

    if [ "$DGB_TESTNET_PORT_TEST_ADDRESS" != "" ]; then
        DGB_TESTNET_PORT_TEST_QUERY_CMD="${DGB_PORT_TEST_QUERY_CMD_1}${DGB_PORT_TEST_QUERY_CMD_2}${DGB_PORT_TEST_QUERY_CMD_3}${DGB_TESTNET_PORT_TEST_ADDRESS}${DGB_PORT_TEST_QUERY_CMD_5}${DGB_PORT_TEST_QUERY_CMD_6_TESTNET}${DGB_PORT_TEST_QUERY_CMD_7}${DGB_PORT_TEST_QUERY_CMD_8_TESTNET}${DGB_PORT_TEST_QUERY_CMD_9}"
    else
        DGB_TESTNET_PORT_TEST_QUERY_CMD="${DGB_PORT_TEST_QUERY_CMD_1}${DGB_PORT_TEST_QUERY_CMD_2}?port=${DGB_PORT_TEST_QUERY_CMD_6_TESTNET}${DGB_PORT_TEST_QUERY_CMD_7}${DGB_PORT_TEST_QUERY_CMD_8_TESTNET}${DGB_PORT_TEST_QUERY_CMD_9}"
    fi

    DGB_TESTNET_LISTEN_PORT=$DGB2_LISTEN_PORT
    DGB_TESTNET_CONNECTIONS=$DGB2_CONNECTIONS
    DGB_TESTNET_STATUS=$DGB2_STATUS
    if [ "$DGB2_STATUS" = "running" ]; then
        DO_TESTNET_PORT_TEST="YES"
    fi
fi


if [ $VERBOSE_MODE = true ]; then
    printf "    ========= ${txtbylw}Troubleshooting (Verbose Mode)${txtrst} ========="  && tput el && printf "\\n" 

    if [ "$DGB_MAINNET_PORT_TEST_QUERY_CMD" != "" ]; then
      echo "     DigiByte Mainnet Port Test Query:"
      echo "     $DGB_MAINNET_PORT_TEST_QUERY_CMD"
    fi
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_CMD" != "" ]; then
      echo "     DigiByte Testnet Port Test Query:"
      echo "     $DGB_TESTNET_PORT_TEST_QUERY_CMD"
    fi

    printf "           ==================================================" && tput el && printf "\\n\\n"
fi

# Perform a DigiByte MAINNET port test
if [ "$DO_MAINNET_PORT_TEST" = "YES" ]; then

    str="Is DigiByte MAINNET listening port $DGB_MAINNET_LISTEN_PORT OPEN? ... "
    printf "%b %s" "${INFO}" "${str}" 

    # Query DigiByte Port tester - https://porttest.diginode.tools
    DGB_MAINNET_PORT_TEST_QUERY=$(eval $DGB_MAINNET_PORT_TEST_QUERY_CMD) 

    # Check for port test error
    DGB_MAINNET_PORT_TEST_QUERY_ERROR=$(echo $DGB_MAINNET_PORT_TEST_QUERY | grep -Eo "error")
    if [ "$DGB_MAINNET_PORT_TEST_QUERY" = "error" ] || [ "$DGB_MAINNET_PORT_TEST_QUERY" = "" ]; then
        DGB_MAINNET_PORT_FWD_STATUS="TEST_ERROR"
    fi

    DGB_MAINNET_PORT_TEST_QUERY_ID=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .id | sed 's/"//g')
    DGB_MAINNET_PORT_TEST_QUERY_TIME=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .time | sed 's/"//g')
    DGB_MAINNET_PORT_TEST_QUERY_NETWORK=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .network | sed 's/"//g')
    DGB_MAINNET_PORT_TEST_QUERY_PORTSTATUS=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .port_status | sed 's/"//g')
    DGB_MAINNET_PORT_TEST_QUERY_HANDSHAKE=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .handshake | sed 's/"//g')                   ## new
    DGB_MAINNET_PORT_TEST_QUERY_USERAGENT=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .user_agent | sed 's/"//g')
    DGB_MAINNET_PORT_TEST_QUERY_PROTOCOL_VER=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .protocol_version | sed 's/"//g')                   ## new
    DGB_MAINNET_PORT_TEST_QUERY_BLOCKCOUNT=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .blocks | sed 's/"//g')
    DGB_MAINNET_PORT_TEST_QUERY_LOCATION=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .location | sed 's/"//g')
    DGB_MAINNET_PORT_TEST_QUERY_ISP=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .isp | sed 's/"//g')
    DGB_MAINNET_PORT_TEST_QUERY_CITY=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .city | sed 's/"//g')                   ## new
    DGB_MAINNET_PORT_TEST_QUERY_REGION=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .region | sed 's/"//g')                   ## new
    DGB_MAINNET_PORT_TEST_QUERY_COUNTRY=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .country | sed 's/"//g')
    DGB_MAINNET_PORT_TEST_QUERY_MESSAGE=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .message | sed 's/"//g')
    DGB_MAINNET_PORT_TEST_QUERY_CACHED=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .cached_data | sed 's/"//g')

    # Get port test query ID
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_ID" != "" ]; then
        DGB_MAINNET_PORT_TEST_ID=$DGB_MAINNET_PORT_TEST_QUERY_ID
    fi

    # Port test - Get time
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_TIME" != "" ]; then
        DGB_MAINNET_PORT_TEST_TIME="$DGB_MAINNET_PORT_TEST_QUERY_TIME"
    fi

    # Check network and capitalize
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_NETWORK" != "" ]; then
        DGB_MAINNET_PORT_TEST_NETWORK=$(echo $DGB_MAINNET_PORT_TEST_QUERY_NETWORK | tr '[:lower:]' '[:upper:]')
    fi

    # Port test - IS port being forwarded correctly?
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_PORTSTATUS" = "open" ] && [ "$DGB_MAINNET_PORT_TEST_QUERY_HANDSHAKE" = "successful" ]; then
        DGB_MAINNET_PORT_FWD_STATUS="OPEN"
    elif [ "$DGB_MAINNET_PORT_TEST_QUERY_PORTSTATUS" = "closed" ] || [ "$DGB_MAINNET_PORT_TEST_QUERY_HANDSHAKE" = "failed" ]; then
        DGB_MAINNET_PORT_FWD_STATUS="CLOSED" 
    elif [ "$DGB_MAINNET_PORT_TEST_QUERY_PORTSTATUS" = "" ]; then
        DGB_MAINNET_PORT_FWD_STATUS="TEST_ERROR"
    fi

    # Port test - get user agent
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_USERAGENT" != "" ]; then
        # Remove leading/trailing slashes and replace colon with " Core v"
        DGB_MAINNET_PORT_TEST_USERAGENT=$(echo "$DGB_MAINNET_PORT_TEST_QUERY_USERAGENT" | sed -E 's#^/##; s#/$##; s#:# Core v#')
    fi

    # Port test - Get protocol version
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_PROTOCOL_VER" != "" ]; then
        DGB_MAINNET_PORT_TEST_PROTOCOL_VER=$DGB_MAINNET_PORT_TEST_QUERY_PROTOCOL_VER
    fi

    # Port test - Get Block Height
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_BLOCKCOUNT" != "" ]; then
        DGB_MAINNET_PORT_TEST_BLOCKCOUNT=$(printf "%'d" $DGB_MAINNET_PORT_TEST_QUERY_BLOCKCOUNT)
    fi

    # Port test - Get ISP
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_ISP" != "" ] && [ "$DGB_MAINNET_PORT_TEST_QUERY_ISP" != "null" ]; then
        DGB_MAINNET_PORT_TEST_ISP=$DGB_MAINNET_PORT_TEST_QUERY_ISP
    fi

    # Port test - Get Location - onion
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_LOCATION" != "" ] && [ "$DGB_MAINNET_PORT_TEST_QUERY_LOCATION" != "null" ]; then
        DGB_MAINNET_PORT_TEST_LOCATION=$DGB_MAINNET_PORT_TEST_QUERY_LOCATION
    fi

    # Port test - Get Location
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_CITY" != "" ] && [ "$DGB_MAINNET_PORT_TEST_QUERY_CITY" != "null" ] && [ "$DGB_MAINNET_PORT_TEST_QUERY_REGION" != "" ] && [ "$DGB_MAINNET_PORT_TEST_QUERY_COUNTRY" != "" ]; then
        DGB_MAINNET_PORT_TEST_LOCATION="$DGB_MAINNET_PORT_TEST_QUERY_CITY, $DGB_MAINNET_PORT_TEST_QUERY_REGION, $DGB_MAINNET_PORT_TEST_QUERY_COUNTRY"
    fi

    # Port test - Get Message
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_MESSAGE" != "" ]; then
        DGB_MAINNET_PORT_TEST_MESSAGE=$DGB_MAINNET_PORT_TEST_QUERY_MESSAGE
    fi

    # Port test - Get Cached
    if [ "$DGB_MAINNET_PORT_TEST_QUERY_CACHED" != "" ]; then
        DGB_MAINNET_PORT_TEST_CACHED=$DGB_MAINNET_PORT_TEST_QUERY_CACHED
    fi




    if [ "$DGB_MAINNET_PORT_FWD_STATUS" = "OPEN" ] || [ "$DGB_MAINNET_PORT_FWD_STATUS" = "CLOSED" ]; then

        if [ "$DGB_MAINNET_PORT_FWD_STATUS" = "OPEN" ]; then

            printf "%b%b %s YES!\\n" "${OVER}" "${TICK}" "${str}" 
            printf "\\n" 
            printf "%b ${txtbgrn}$DGB_MAINNET_PORT_TEST_MESSAGE${txtrst}\\n" "${INDENT}"
            printf "\\n" 
            printf "%b DigiByte $DGB_MAINNET_PORT_TEST_NETWORK found at $DGB_MAINNET_PORT_TEST_ADDRESS:\\n" "${INDENT}"
            printf "\\n"

            sed -i -e "/^DGB_MAINNET_PORT_FWD_STATUS=/s|.*|DGB_MAINNET_PORT_FWD_STATUS=\"$DGB_MAINNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE          
            DGB_MAINNET_PORT_TEST_ENABLED="NO"
            sed -i -e "/^DGB_MAINNET_PORT_TEST_ENABLED=/s|.*|DGB_MAINNET_PORT_TEST_ENABLED=\"$DGB_MAINNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE 
            DGB_MAINNET_PORT_TEST_PASS_DATE=$PORT_TEST_DATE
            sed -i -e "/^DGB_MAINNET_PORT_TEST_PASS_DATE=/s|.*|DGB_MAINNET_PORT_TEST_PASS_DATE=\"$DGB_MAINNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_TEST_EXTERNAL_IP=$IP4_EXTERNAL
            sed -i -e "/^DGB_MAINNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_MAINNET_PORT_TEST_EXTERNAL_IP=\"$DGB_MAINNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_NUMBER_SAVED=$DGB_LISTEN_PORT
            sed -i -e "/^DGB_MAINNET_PORT_NUMBER_SAVED=/s|.*|DGB_MAINNET_PORT_NUMBER_SAVED=\"$DGB_MAINNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

            display_port_test_credentials="yes"

        elif [ "$DGB_MAINNET_PORT_FWD_STATUS" = "CLOSED" ]; then

            printf "%b%b %s NO!\\n" "${OVER}" "${CROSS}" "${str}" 
            printf "\\n" 
            printf "%b ${txtbred}$DGB_MAINNET_PORT_TEST_MESSAGE${txtrst}\\n" "${INDENT}"
            printf "\\n"   

            DGB_MAINNET_PORT_TEST_ENABLED="YES"
            sed -i -e "/^DGB_MAINNET_PORT_TEST_ENABLED=/s|.*|DGB_MAINNET_PORT_TEST_ENABLED=\"$DGB_MAINNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_FWD_STATUS="CLOSED"
            sed -i -e "/^DGB_MAINNET_PORT_FWD_STATUS=/s|.*|DGB_MAINNET_PORT_FWD_STATUS=\"$DGB_MAINNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_TEST_PASS_DATE=""
            sed -i -e "/^DGB_MAINNET_PORT_TEST_PASS_DATE=/s|.*|DGB_MAINNET_PORT_TEST_PASS_DATE=|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_MAINNET_TEST_EXTERNAL_IP=""
            sed -i -e "/^DGB_MAINNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_MAINNET_PORT_TEST_EXTERNAL_IP=\"$DGB_MAINNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE

            display_port_test_credentials="yes"
            display_port_forward_instructions="yes"

        fi

        if [ "$DGB_MAINNET_PORT_TEST_ID" != "" ]; then
            printf "%b               ID:  ${DGB_MAINNET_PORT_TEST_ID}\\n" "${INDENT}"
        fi
        if [ "$DGB_MAINNET_PORT_TEST_TIME" != "" ]; then
            printf "%b             Time:  ${DGB_MAINNET_PORT_TEST_TIME}\\n" "${INDENT}"
        fi
        if [ "$DGB_MAINNET_PORT_TEST_USERAGENT" != "" ]; then
            printf "%b       User Agent:  ${DGB_MAINNET_PORT_TEST_USERAGENT}\\n" "${INDENT}"
        fi   
        if [ "$DGB_MAINNET_PORT_TEST_PROTOCOL_VER" != "" ]; then
            printf "%b Protocol Version:  ${DGB_MAINNET_PORT_TEST_PROTOCOL_VER}\\n" "${INDENT}"
        fi       
        if [ "$DGB_MAINNET_PORT_TEST_BLOCKCOUNT" != "" ]; then
            printf "%b     Block Height:  $DGB_MAINNET_PORT_TEST_BLOCKCOUNT\\n" "${INDENT}"
        fi
        if [ "$DGB_MAINNET_PORT_TEST_ISP" != "" ]; then
            printf "%b              ISP:  $DGB_MAINNET_PORT_TEST_ISP\\n" "${INDENT}"
        fi
        if [ "$DGB_MAINNET_PORT_TEST_LOCATION" != "" ]; then
            printf "%b         Location:  $DGB_MAINNET_PORT_TEST_LOCATION\\n" "${INDENT}"
        fi
        if [ "$DGB_MAINNET_PORT_TEST_CACHED" != "" ]; then
            printf "%b     Cached Data?:  $DGB_MAINNET_PORT_TEST_CACHED\\n" "${INDENT}"
        fi
        printf "\\n"
        printf "\\n"  

    elif [ "$DGB_MAINNET_PORT_FWD_STATUS" = "TEST_ERROR" ]; then

        if [ $DGB_MAINNET_CONNECTIONS -gt 10 ]; then    

            printf "%b%b %s YES!\\n" "${OVER}" "${TICK}" "${str}"  
            printf "\\n"
            printf "%b ${txtbgrn}Success! Port $DGB_MAINNET_LISTEN_PORT is OPEN.${txtrst}\\n" "${INDENT}"
            printf "\\n" 
            printf "%b NOTE: The port testing service is currently unavailable. However,\\n" "${INFO}"
            printf "%b       you currently have more that 10 connections to other nodes which\\n" "${INDENT}"
            printf "%b       means that port $DGB_MAINNET_LISTEN_PORT is likely open.\\n" "${INDENT}"
            printf "\\n"

            DGB_MAINNET_PORT_TEST_ENABLED="NO"
            sed -i -e "/^DGB_MAINNET_PORT_TEST_ENABLED=/s|.*|DGB_MAINNET_PORT_TEST_ENABLED=\"$DGB_MAINNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE 
            DGB_MAINNET_PORT_FWD_STATUS="OPEN"
            sed -i -e "/^DGB_MAINNET_PORT_FWD_STATUS=/s|.*|DGB_MAINNET_PORT_FWD_STATUS=\"$DGB_MAINNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_TEST_PASS_DATE=$PORT_TEST_DATE
            sed -i -e "/^DGB_MAINNET_PORT_TEST_PASS_DATE=/s|.*|DGB_MAINNET_PORT_TEST_PASS_DATE=\"$DGB_MAINNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_TEST_EXTERNAL_IP=$IP4_EXTERNAL
            sed -i -e "/^DGB_MAINNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_MAINNET_PORT_TEST_EXTERNAL_IP=\"$DGB_MAINNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_NUMBER_SAVED=$DGB_LISTEN_PORT
            sed -i -e "/^DGB_MAINNET_PORT_NUMBER_SAVED=/s|.*|DGB_MAINNET_PORT_NUMBER_SAVED=\"$DGB_MAINNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE
        
        else

            printf "%b%b %s POSSIBLY NOT!\\n" "${OVER}" "${WARN}" "${str}"
            printf "\\n" 
            printf "%b NOTE: The port testing service is currently unavailable. Your connection count \\n" "${INFO}"
            printf "%b       is also currently 8 or lower so it is not possible to determine if\\n" "${INDENT}"
            printf "%b       port $DGB_MAINNET_LISTEN_PORT is open or not. Try running the test again later.\\n" "${INDENT}"
            printf "\\n"

            DGB_MAINNET_PORT_TEST_ENABLED="YES"
            sed -i -e "/^DGB_MAINNET_PORT_TEST_ENABLED=/s|.*|DGB_MAINNET_PORT_TEST_ENABLED=\"$DGB_MAINNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_FWD_STATUS="CLOSED"
            sed -i -e "/^DGB_MAINNET_PORT_FWD_STATUS=/s|.*|DGB_MAINNET_PORT_FWD_STATUS=\"$DGB_MAINNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_MAINNET_TEST_PASS_DATE=""
            sed -i -e "/^DGB_MAINNET_PORT_TEST_PASS_DATE=/s|.*|DGB_MAINNET_PORT_TEST_PASS_DATE=|" $DGNT_SETTINGS_FILE
            DGB_MAINNET_PORT_MAINNET_TEST_EXTERNAL_IP=""
            sed -i -e "/^DGB_MAINNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_MAINNET_PORT_TEST_EXTERNAL_IP=\"$DGB_MAINNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE

            display_port_forward_instructions="yes"

        fi

    fi

elif [ "$DGB_MAINNET_STATUS" = "startingup" ] && [ "$DGB_MAINNET_PORT_TEST_ENABLED" = "YES" ]; then

        str="Is DigiByte MAINNET listening port $DGB_MAINNET_LISTEN_PORT OPEN? ... "
        printf "%b %s" "${INFO}" "${str}" 

        printf "%b%b %s TEST SKIPPED!\\n" "${OVER}" "${SKIP}" "${str}"  
        printf "\\n"
        printf "%b ${txtbylw}Your DigiByte MAINNET Node is in the process of starting up.${txtrst}\\n" "${INDENT}"
        printf "%b ${txtbylw}Try again in a few minutes...${txtrst}\\n" "${INDENT}"
        printf "\\n"

elif [ "$DGB_MAINNET_STATUS" = "stopped" ] && [ "$DGB_MAINNET_PORT_TEST_ENABLED" = "YES" ]; then

        str="Is DigiByte MAINNET listening port $DGB_MAINNET_LISTEN_PORT OPEN? ... "
        printf "%b %s" "${INFO}" "${str}" 

        printf "%b%b %s TEST SKIPPED!\\n" "${OVER}" "${SKIP}" "${str}"  
        printf "\\n"
        printf "%b Your DigiByte MAINNET Node is not running.\\n" "${INDENT}"
        printf "\\n"

elif [ "$DGB_MAINNET_PORT_TEST_ENABLED" = "NO" ]; then

        str="Is DigiByte MAINNET listening port $DGB_MAINNET_LISTEN_PORT OPEN? ... "
        printf "%b %s" "${INFO}" "${str}" 

        printf "%b%b %s TEST SKIPPED!\\n" "${OVER}" "${SKIP}" "${str}"  
        printf "\\n"
        printf "%b ${txtbgrn}Port $DGB_MAINNET_LISTEN_PORT is OPEN. You have already passed this test.${txtrst}\\n" "${INDENT}"
        printf "\\n"

fi

# Sleep between port tests to prevent spamming server
sleep 2

# Perform a DigiByte TESTNET port test
if [ "$DO_TESTNET_PORT_TEST" = "YES" ]; then

    str="Is DigiByte TESTNET listening port $DGB_TESTNET_LISTEN_PORT OPEN? ... "
    printf "%b %s" "${INFO}" "${str}" 

    # Query DigiByte Port tester - https://porttest.diginode.tools
    DGB_TESTNET_PORT_TEST_QUERY=$(eval $DGB_TESTNET_PORT_TEST_QUERY_CMD) 

    # Check for port test error
    DGB_TESTNET_PORT_TEST_QUERY_ERROR=$(echo $DGB_TESTNET_PORT_TEST_QUERY | grep -Eo "error")
    if [ "$DGB_TESTNET_PORT_TEST_QUERY" = "error" ] || [ "$DGB_TESTNET_PORT_TEST_QUERY" = "" ]; then
        DGB_TESTNET_PORT_FWD_STATUS="TEST_ERROR"
    fi

    DGB_TESTNET_PORT_TEST_QUERY_ID=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .id | sed 's/"//g')
    DGB_TESTNET_PORT_TEST_QUERY_TIME=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .time | sed 's/"//g')
    DGB_TESTNET_PORT_TEST_QUERY_NETWORK=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .network | sed 's/"//g')
    DGB_TESTNET_PORT_TEST_QUERY_PORTSTATUS=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .port_status | sed 's/"//g')
    DGB_TESTNET_PORT_TEST_QUERY_HANDSHAKE=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .handshake | sed 's/"//g')                   ## new
    DGB_TESTNET_PORT_TEST_QUERY_USERAGENT=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .user_agent | sed 's/"//g')
    DGB_TESTNET_PORT_TEST_QUERY_PROTOCOL_VER=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .protocol_version | sed 's/"//g')                   ## new
    DGB_TESTNET_PORT_TEST_QUERY_BLOCKCOUNT=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .blocks | sed 's/"//g')
    DGB_TESTNET_PORT_TEST_QUERY_LOCATION=$(echo $DGB_MAINNET_PORT_TEST_QUERY | jq .location | sed 's/"//g')
    DGB_TESTNET_PORT_TEST_QUERY_ISP=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .isp | sed 's/"//g')
    DGB_TESTNET_PORT_TEST_QUERY_CITY=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .city | sed 's/"//g')                   ## new
    DGB_TESTNET_PORT_TEST_QUERY_REGION=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .region | sed 's/"//g')                   ## new
    DGB_TESTNET_PORT_TEST_QUERY_COUNTRY=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .country | sed 's/"//g')
    DGB_TESTNET_PORT_TEST_QUERY_MESSAGE=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .message | sed 's/"//g')
    DGB_TESTNET_PORT_TEST_QUERY_CACHED=$(echo $DGB_TESTNET_PORT_TEST_QUERY | jq .cached_data | sed 's/"//g')

    # Get port test query ID
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_ID" != "" ]; then
        DGB_TESTNET_PORT_TEST_ID=$DGB_TESTNET_PORT_TEST_QUERY_ID
    fi

    # Port test - Get time
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_TIME" != "" ]; then
        DGB_TESTNET_PORT_TEST_TIME="$DGB_TESTNET_PORT_TEST_QUERY_TIME"
    fi

    # Check network and capitalize
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_NETWORK" != "" ]; then
        DGB_TESTNET_PORT_TEST_NETWORK=$(echo $DGB_TESTNET_PORT_TEST_QUERY_NETWORK | tr '[:lower:]' '[:upper:]')
    fi

    # Port test - IS port open?
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_PORTSTATUS" = "open" ] && [ "$DGB_TESTNET_PORT_TEST_QUERY_HANDSHAKE" = "successful" ]; then
        DGB_TESTNET_PORT_FWD_STATUS="OPEN"
    elif [ "$DGB_TESTNET_PORT_TEST_QUERY_PORTSTATUS" = "closed" ] || [ "$DGB_TESTNET_PORT_TEST_QUERY_PORTSTATUS" = "failed" ]; then
        DGB_TESTNET_PORT_FWD_STATUS="CLOSED" 
    elif [ "$DGB_TESTNET_PORT_TEST_QUERY_PORTSTATUS" = "" ]; then
        DGB_TESTNET_PORT_FWD_STATUS="TEST_ERROR"
    fi

    # Port test - get user agent
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_USERAGENT" != "" ]; then
        # Remove leading/trailing slashes and replace colon with " Core v"
        DGB_TESTNET_PORT_TEST_USERAGENT=$(echo "$DGB_TESTNET_PORT_TEST_QUERY_USERAGENT" | sed -E 's#^/##; s#/$##; s#:# Core v#')
    fi

    # Port test - Get protocol version
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_PROTOCOL_VER" != "" ]; then
        DGB_TESTNET_PORT_TEST_PROTOCOL_VER=$DGB_TESTNET_PORT_TEST_QUERY_PROTOCOL_VER
    fi

    # Port test - Get Block Height
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_BLOCKCOUNT" != "" ]; then
        DGB_TESTNET_PORT_TEST_BLOCKCOUNT=$(printf "%'d" $DGB_TESTNET_PORT_TEST_QUERY_BLOCKCOUNT)
    fi

    # Port test - Get ISP
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_ISP" != "" ] && [ "$DGB_TESTNET_PORT_TEST_QUERY_ISP" != "null" ]; then
        DGB_TESTNET_PORT_TEST_ISP=$DGB_TESTNET_PORT_TEST_QUERY_ISP
    fi

    # Port test - Get Location - onion
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_LOCATION" != "" ] && [ "$DGB_TESTNET_PORT_TEST_QUERY_LOCATION" != "null" ]; then
        DGB_TESTNET_PORT_TEST_LOCATION=$DGB_TESTNET_PORT_TEST_QUERY_LOCATION
    fi

    # Port test - Get Location
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_CITY" != "" ] && [ "$DGB_TESTNET_PORT_TEST_QUERY_CITY" != "null" ] && [ "$DGB_TESTNET_PORT_TEST_QUERY_REGION" != "" ] && [ "$DGB_TESTNET_PORT_TEST_QUERY_COUNTRY" != "" ]; then
        DGB_TESTNET_PORT_TEST_LOCATION="$DGB_TESTNET_PORT_TEST_QUERY_CITY, $DGB_TESTNET_PORT_TEST_QUERY_REGION, $DGB_TESTNET_PORT_TEST_QUERY_COUNTRY"
    fi

    # Port test - Get Message
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_MESSAGE" != "" ]; then
        DGB_TESTNET_PORT_TEST_MESSAGE=$DGB_TESTNET_PORT_TEST_QUERY_MESSAGE
    fi

    # Port test - Get Cached
    if [ "$DGB_TESTNET_PORT_TEST_QUERY_CACHED" != "" ]; then
        DGB_TESTNET_PORT_TEST_CACHED=$DGB_TESTNET_PORT_TEST_QUERY_CACHED
    fi


    if [ "$DGB_TESTNET_PORT_FWD_STATUS" = "OPEN" ] || [ "$DGB_TESTNET_PORT_FWD_STATUS" = "CLOSED" ]; then

        if [ "$DGB_TESTNET_PORT_FWD_STATUS" = "OPEN" ]; then

            printf "%b%b %s YES!\\n" "${OVER}" "${TICK}" "${str}" 
            printf "\\n" 
            printf "%b ${txtbgrn}$DGB_TESTNET_PORT_TEST_MESSAGE${txtrst}\\n" "${INDENT}"
            printf "\\n" 
            printf "%b DigiByte $DGB_TESTNET_PORT_TEST_NETWORK found at $DGB_TESTNET_PORT_TEST_ADDRESS:\\n" "${INDENT}"
            printf "\\n"

            sed -i -e "/^DGB_TESTNET_PORT_FWD_STATUS=/s|.*|DGB_TESTNET_PORT_FWD_STATUS=\"$DGB_TESTNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE          
            DGB_TESTNET_PORT_TEST_ENABLED="NO"
            sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE 
            DGB_TESTNET_PORT_TEST_PASS_DATE=$PORT_TEST_DATE
            sed -i -e "/^DGB_TESTNET_PORT_TEST_PASS_DATE=/s|.*|DGB_TESTNET_PORT_TEST_PASS_DATE=\"$DGB_TESTNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_EXTERNAL_IP=$IP4_EXTERNAL
            sed -i -e "/^DGB_TESTNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_TESTNET_PORT_TEST_EXTERNAL_IP=\"$DGB_TESTNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_NUMBER_SAVED=$DGB_LISTEN_PORT
            sed -i -e "/^DGB_TESTNET_PORT_NUMBER_SAVED=/s|.*|DGB_TESTNET_PORT_NUMBER_SAVED=\"$DGB_TESTNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE

            display_port_test_credentials="yes"

        elif [ "$DGB_TESTNET_PORT_FWD_STATUS" = "CLOSED" ]; then

            printf "%b%b %s NO!\\n" "${OVER}" "${CROSS}" "${str}" 
            printf "\\n" 
            printf "%b ${txtbred}$DGB_TESTNET_PORT_TEST_MESSAGE${txtrst}\\n" "${INDENT}"
            printf "\\n"   

            DGB_TESTNET_PORT_TEST_ENABLED="YES"
            sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_FWD_STATUS="CLOSED"
            sed -i -e "/^DGB_TESTNET_PORT_FWD_STATUS=/s|.*|DGB_TESTNET_PORT_FWD_STATUS=\"$DGB_TESTNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_PASS_DATE=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_PASS_DATE=/s|.*|DGB_TESTNET_PORT_TEST_PASS_DATE=|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TESTNET_TEST_EXTERNAL_IP=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_TESTNET_PORT_TEST_EXTERNAL_IP=\"$DGB_TESTNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE

            display_port_test_credentials="yes"
            display_port_forward_instructions="yes"

        fi

        if [ "$DGB_TESTNET_PORT_TEST_ID" != "" ]; then
            printf "%b               ID:  ${DGB_TESTNET_PORT_TEST_ID}\\n" "${INDENT}"
        fi
        if [ "$DGB_TESTNET_PORT_TEST_TIME" != "" ]; then
            printf "%b             Time:  ${DGB_TESTNET_PORT_TEST_TIME}\\n" "${INDENT}"
        fi
        if [ "$DGB_TESTNET_PORT_TEST_USERAGENT" != "" ]; then
            printf "%b       User Agent:  ${DGB_TESTNET_PORT_TEST_USERAGENT}\\n" "${INDENT}"
        fi   
        if [ "$DGB_TESTNET_PORT_TEST_PROTOCOL_VER" != "" ]; then
            printf "%b Protocol Version:  ${DGB_TESTNET_PORT_TEST_PROTOCOL_VER}\\n" "${INDENT}"
        fi       
        if [ "$DGB_TESTNET_PORT_TEST_BLOCKCOUNT" != "" ]; then
            printf "%b     Block Height:  $DGB_TESTNET_PORT_TEST_BLOCKCOUNT\\n" "${INDENT}"
        fi
        if [ "$DGB_TESTNET_PORT_TEST_ISP" != "" ]; then
            printf "%b              ISP:  $DGB_TESTNET_PORT_TEST_ISP\\n" "${INDENT}"
        fi
        if [ "$DGB_TESTNET_PORT_TEST_LOCATION" != "" ]; then
            printf "%b         Location:  $DGB_TESTNET_PORT_TEST_LOCATION\\n" "${INDENT}"
        fi
        if [ "$DGB_TESTNET_PORT_TEST_CACHED" != "" ]; then
            printf "%b     Cached Data?:  $DGB_TESTNET_PORT_TEST_CACHED\\n" "${INDENT}"
        fi
        printf "\\n"
        printf "\\n" 

    elif [ "$DGB_TESTNET_PORT_FWD_STATUS" = "TEST_ERROR" ]; then

        if [ $DGB_TESTNET_CONNECTIONS -gt 10 ]; then    

            printf "%b%b %s YES!\\n" "${OVER}" "${TICK}" "${str}"  
            printf "\\n"
            printf "%b ${txtbgrn}Success! Port $DGB_TESTNET_LISTEN_PORT is OPEN.${txtrst}\\n" "${INDENT}"
            printf "\\n" 
            printf "%b NOTE: The port testing service is currently unavailable. However,\\n" "${INFO}"
            printf "%b       you currently have more that 10 connections to other nodes which\\n" "${INDENT}"
            printf "%b       means that port $DGB_TESTNET_LISTEN_PORT is likely open.\\n" "${INDENT}"
            printf "\\n"

            DGB_TESTNET_PORT_TEST_ENABLED="NO"
            sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE 
            DGB_TESTNET_PORT_FWD_STATUS="OPEN"
            sed -i -e "/^DGB_TESTNET_PORT_FWD_STATUS=/s|.*|DGB_TESTNET_PORT_FWD_STATUS=\"$DGB_TESTNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_PASS_DATE=$PORT_TEST_DATE
            sed -i -e "/^DGB_TESTNET_PORT_TEST_PASS_DATE=/s|.*|DGB_TESTNET_PORT_TEST_PASS_DATE=\"$DGB_TESTNET_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TEST_EXTERNAL_IP=$IP4_EXTERNAL
            sed -i -e "/^DGB_TESTNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_TESTNET_PORT_TEST_EXTERNAL_IP=\"$DGB_TESTNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_NUMBER_SAVED=$DGB_LISTEN_PORT
            sed -i -e "/^DGB_TESTNET_PORT_NUMBER_SAVED=/s|.*|DGB_TESTNET_PORT_NUMBER_SAVED=\"$DGB_TESTNET_PORT_NUMBER_SAVED\"|" $DGNT_SETTINGS_FILE
        
        else

            printf "%b%b %s POSSIBLY NOT!\\n" "${OVER}" "${WARN}" "${str}"
            printf "\\n" 
            printf "%b NOTE: The port testing service is currently unavailable. Your connection count \\n" "${INFO}"
            printf "%b       is also currently 8 or lower so it is not possible to determine if\\n" "${INDENT}"
            printf "%b       port $DGB_TESTNET_LISTEN_PORT is open or not. Try running the test again later.\\n" "${INDENT}"
            printf "\\n"

            DGB_TESTNET_PORT_TEST_ENABLED="YES"
            sed -i -e "/^DGB_TESTNET_PORT_TEST_ENABLED=/s|.*|DGB_TESTNET_PORT_TEST_ENABLED=\"$DGB_TESTNET_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_FWD_STATUS="CLOSED"
            sed -i -e "/^DGB_TESTNET_PORT_FWD_STATUS=/s|.*|DGB_TESTNET_PORT_FWD_STATUS=\"$DGB_TESTNET_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TESTNET_TEST_PASS_DATE=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_PASS_DATE=/s|.*|DGB_TESTNET_PORT_TEST_PASS_DATE=|" $DGNT_SETTINGS_FILE
            DGB_TESTNET_PORT_TESTNET_TEST_EXTERNAL_IP=""
            sed -i -e "/^DGB_TESTNET_PORT_TEST_EXTERNAL_IP=/s|.*|DGB_TESTNET_PORT_TEST_EXTERNAL_IP=\"$DGB_TESTNET_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE

            display_port_forward_instructions="yes"

        fi

    fi

elif [ "$DGB_TESTNET_STATUS" = "startingup" ] && [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "YES" ]; then

        str="Is DigiByte TESTNET listening port $DGB_TESTNET_LISTEN_PORT OPEN? ... "
        printf "%b %s" "${INFO}" "${str}" 

        printf "%b%b %s TEST SKIPPED!\\n" "${OVER}" "${SKIP}" "${str}"  
        printf "\\n"
        printf "%b ${txtbylw}Your DigiByte TESTNET Node is in the process of starting up.${txtrst}\\n" "${INDENT}"
        printf "%b ${txtbylw}Try again in a few minutes...${txtrst}\\n" "${INDENT}"
        printf "\\n"

elif [ "$DGB_TESTNET_STATUS" = "stopped" ] && [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "YES" ]; then

        str="Is DigiByte TESTNET listening port $DGB_TESTNET_LISTEN_PORT OPEN? ... "
        printf "%b %s" "${INFO}" "${str}" 

        printf "%b%b %s TEST SKIPPED!\\n" "${OVER}" "${SKIP}" "${str}"  
        printf "\\n"
        printf "%b Your DigiByte TESTNET Node is not running.\\n" "${INDENT}"
        printf "\\n"

elif [ "$DGB_TESTNET_PORT_TEST_ENABLED" = "NO" ]; then

        str="Is DigiByte TESTNET listening port $DGB_TESTNET_LISTEN_PORT OPEN? ... "
        printf "%b %s" "${INFO}" "${str}" 

        printf "%b%b %s TEST SKIPPED!\\n" "${OVER}" "${SKIP}" "${str}"  
        printf "\\n"
        printf "%b ${txtbgrn}Port $DGB_TESTNET_LISTEN_PORT is OPEN. You have already passed this test.${txtrst}\\n" "${INDENT}"
        printf "\\n"

fi


# Display Port Test Credits
if [ "$display_port_test_credentials" = "yes" ]; then
       printf "%b DigiByte Port Tester: https://porttest.diginode.tools\\n" "${INFO}"
       printf "\\n"
fi

# Display DigiByte Port Forwarding instructions
if [ "$display_port_forward_instructions" = "yes" ] && [ "$DGB_DUAL_NODE" = "YES" ] && [ "$DGB_MAINNET_PORT_FWD_STATUS" = "CLOSED" ] && [ "$DGB_TESTNET_PORT_FWD_STATUS" = "CLOSED" ]; then

    printf "\\n"
    printf "%b IMPORTANT: For other DigiByte Nodes on the network to find yours, you need\\n" "${INFO}"
    printf "%b to forward ports $DGB_LISTEN_PORT ($DGB_NETWORK_CURRENT) and $DGB2_LISTEN_PORT (TESTNET) on your router. If not, the number of\\n" "${INDENT}"
    printf "%b potential inbound connections for each node is limited to around 8. For help, visit:\\n" "${INDENT}"
    printf "%b $DGBH_URL_PORTFWD\\n" "${INDENT}"
    printf "\\n"  

elif [ "$display_port_forward_instructions" = "yes" ] && [ "$DGB_DUAL_NODE" = "NO" ] && [ "$DGB_MAINNET_PORT_FWD_STATUS" = "CLOSED" ]; then

    printf "\\n"
    printf "%b IMPORTANT: For other DigiByte Nodes on the mainnet network to find this one, you need\\n" "${INFO}"
    printf "%b to forward port $DGB_MAINNET_LISTEN_PORT on your router. If not, the number of potential inbound\\n" "${INDENT}"
    printf "%b connections is limited to 8. For help, visit:\\n" "${INDENT}"
    printf "%b $DGBH_URL_PORTFWD\\n" "${INDENT}"
    printf "\\n"   

elif [ "$display_port_forward_instructions" = "yes" ] && [ "$DGB_DUAL_NODE" = "NO" ] && [ "$DGB_TESTNET_PORT_FWD_STATUS" = "CLOSED" ]; then

    printf "\\n"
    printf "%b IMPORTANT: For other DigiByte Nodes on the testnet network to find this one, you need\\n" "${INFO}"
    printf "%b to forward port $DGB_TESTNET_LISTEN_PORT on your router. If not, the number of potential inbound\\n" "${INDENT}"
    printf "%b connections is limited to 8. For help, visit:\\n" "${INDENT}"
    printf "%b $DGBH_URL_PORTFWD\\n" "${INDENT}"
    printf "\\n"
fi



if [ "$DGA_STATUS" = "running" ] && [ "$IPFS_PORT_TEST_ENABLED" = "YES" ]; then

    str="Is IPFS port $IPFS_PORT_NUMBER OPEN? ... "
    printf "%b %s" "${INFO}" "${str}" 

    IPFS_PORT_TEST_QUERY=$(curl --max-time 10 localhost:8090/api/digiassetX/ipfs/check.json 2>/dev/null)

    if [ $? -eq 0 ]; then

        if [ "$IPFS_PORT_TEST_QUERY" = "true" ]; then
            printf "%b%b %s YES!\\n" "${OVER}" "${TICK}" "${str}"  
            printf "\\n"
            printf "%b ${txtbgrn}Success! Port $IPFS_PORT_NUMBER is OPEN.${txtrst}\\n" "${INDENT}"
            printf "\\n"

            IPFS_PORT_TEST_ENABLED="NO"
            sed -i -e "/^IPFS_PORT_TEST_ENABLED=/s|.*|IPFS_PORT_TEST_ENABLED=\"$IPFS_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE 
            IPFS_PORT_FWD_STATUS="OPEN"
            sed -i -e "/^IPFS_PORT_FWD_STATUS=/s|.*|IPFS_PORT_FWD_STATUS=\"$IPFS_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_TEST_PASS_DATE=$PORT_TEST_DATE
            sed -i -e "/^IPFS_PORT_TEST_PASS_DATE=/s|.*|IPFS_PORT_TEST_PASS_DATE=\"$IPFS_PORT_TEST_PASS_DATE\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_TEST_EXTERNAL_IP=$IP4_EXTERNAL
            sed -i -e "/^IPFS_PORT_TEST_EXTERNAL_IP=/s|.*|IPFS_PORT_TEST_EXTERNAL_IP=\"$IPFS_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE

            sed -i -e "/^IPFS_PORT_NUMBER_SAVED=/s|.*|IPFS_PORT_NUMBER_SAVED=\"$IPFS_PORT_NUMBER\"|" $DGNT_SETTINGS_FILE
        fi

        if [ "$IPFS_PORT_TEST_QUERY" = "false" ]; then
            printf "%b%b %s NO!\\n" "${OVER}" "${CROSS}" "${str}" 
            printf "\\n" 
            printf "%b ${txtbred}Fail! Port $IPFS_PORT_NUMBER is CLOSED.${txtrst}\\n" "${INDENT}"
            printf "\\n"   

            IPFS_PORT_TEST_ENABLED="YES"
            sed -i -e "/^IPFS_PORT_TEST_ENABLED=/s|.*|IPFS_PORT_TEST_ENABLED=\"$IPFS_PORT_TEST_ENABLED\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_FWD_STATUS="CLOSED"
            IPFS_PORT_FWD_STATUS_NOW="CLOSED"
            sed -i -e "/^IPFS_PORT_FWD_STATUS=/s|.*|IPFS_PORT_FWD_STATUS=\"$IPFS_PORT_FWD_STATUS\"|" $DGNT_SETTINGS_FILE
            IPFS_PORT_TEST_PASS_DATE=""
            sed -i -e "/^IPFS_PORT_TEST_PASS_DATE=/s|.*|IPFS_PORT_TEST_PASS_DATE=|" $DGNT_SETTINGS_FILE
            IPFS_PORT_TEST_EXTERNAL_IP=""
            sed -i -e "/^IPFS_PORT_TEST_EXTERNAL_IP=/s|.*|IPFS_PORT_TEST_EXTERNAL_IP=\"$IPFS_PORT_TEST_EXTERNAL_IP\"|" $DGNT_SETTINGS_FILE

        fi

    else
        printf "%b %b ERROR! Response timed out. Is DigiAsset Node running?%b\\n" "${OVER}" "${CROSS}" "${str}" 
    fi

elif [ "$DGA_STATUS" = "stopped" ] && [ "$IPFS_PORT_TEST_ENABLED" = "YES" ]; then

        str="Is IPFS port $IPFS_PORT_NUMBER open? ... "
        printf "%b %s" "${INFO}" "${str}" 

        printf "%b%b %s TEST SKIPPED!\\n" "${OVER}" "${SKIP}" "${str}"  
        printf "\\n"
        printf "%b Your DigiAsset Node is not running.\\n" "${INDENT}"
        printf "\\n"

elif [ "$IPFS_PORT_TEST_ENABLED" = "NO" ]; then

        str="Is IPFS port $IPFS_PORT_NUMBER open? ... "
        printf "%b %s" "${INFO}" "${str}" 

        printf "%b%b %s TEST SKIPPED!\\n" "${OVER}" "${SKIP}" "${str}"  
        printf "\\n"
        printf "%b ${txtbgrn}Port $IPFS_PORT_NUMBER is OPEN. You have already passed this test.${txtrst}\\n" "${INDENT}"
        printf "\\n"

fi

echo ""
echo ""

# Stop recording (and give tee a moment to finish), then celebrate if every port is open
if [ -n "$port_test_log" ]; then
    exec 1>&5 5>&-
    sleep 0.2
    if dgnt_ports_all_open && [ -s "$port_test_log" ]; then
        sleep 1
        dgnt_fireworks "$(< "$port_test_log")"
    fi
    rm -f "$port_test_log"
fi

echo ""
read -t 60 -n 1 -s -r -p "            < Press any key to return to the dashboard. >"

clear -x

loopcounter=0
auto_quit_counter=$(date +%s)

status_loop

}


######################################################
######### PERFORM STARTUP CHECKS #####################
######################################################

startup_checks() {

  # Note: Some of these functions are found in the diginode-setup.sh file

  display_help                     # Display the help screen if the --help or -h flags have been used 
  flag_commands                    # Run a command via a launch flag
  dashboard_title_box              # Clear screen and display title box
# digimon_disclaimer               # Display disclaimer warning during development. Pause for confirmation.
  get_script_location              # Find which folder this script is running in (in case this is an unnoficial DigiNode)
  import_setup_functions           # Import diginode-setup.sh file because it contains functions we need
  diginode_tools_import_settings   # Import diginode.settings file
  generate_node_uid                # Generate a NODE_UID if it does not exist
  diginode_logo_v3                 # Display DigiNode logo    
  is_verbose_mode                  # Display a message if Verbose Mode is enabled
  set_text_editor                  # Set the system text editor
  sys_check                        # Perform basic OS check - is this Linux? Is it 64bit?
  rpi_check                        # Look for Raspberry Pi hardware. If found, only continue if it is compatible.
  get_device_info                  # What the computer is, if it isn't a Raspberry Pi (for the DEVICE row)
  get_os_info                      # Which operating system this is (for the OS row)
  set_sys_variables                # Set various system variables once we know we are on linux
  diginode_tools_create_settings   # Create diginode.settings file (if it does not exist)
  diginode_tools_update_settings   # Update the diginode.settings file if there is a new version
  get_dgnt_local_version           # Get the version of DigiNode Tools that is installed (rather than the stored one)
  disclaimerDialog                 # Display Disclaimer
  get_dgb_releases_file            # Get the verified DigiByte Core releases for the current update group.
  swap_check                       # if this system has 4Gb or less RAM, check there is a swap drive
  digibyte_check_official          # check if this is an official install of DigiByte Core
  is_dgbnode_installed             # Run checks to see if DigiByte Node is present. Exit if it isn't. Import digibyte.conf.
  digiasset_check_official         # check if this is an official install of DigiAsset Node
  is_dganode_installed             # Run checks to see if DigiAsset Node is present. Warn if it isn't.
  is_wallet_enabled                # Check that the DigiByte Core wallet is enabled
  check_dgb_rpc_credentials        # Check the RPC username and password from digibyte.conf file. Warn if not present.
  is_avahi_installed               # Check if avahi-daemon is installed
  is_jq_installed                  # Check if jq is installed
  is_sysstat_installed             # Check if sysstat is installed
  install_required_pkgs            # Install jq and sysstat
  download_digifacts               # Download the digifacts.json file from Github
  firstrun_monitor_configs         # Do some configuration if this is the first time running the DigiNode Dashboard
  firstrun_dganode_configs         # Do some configuration if this is the first time running the DigiAssets Node
  startup_waitpause                # Wait for key press or pause for a few seconds 
}




######################################################
######### RUN SCRIPT FROM HERE #######################
######################################################

DGB_CLI_SPINNER=YES         # Show a spinner if a DigiByte node is slow to answer during the startup checks
startup_checks              # Performs all necessary startup checks
pre_loop                    # Run this just before starting the loop
DGB_CLI_SPINNER=NO          # The Dashboard shows its own status (and spinner) from here
status_loop                 # Run the status monitor loop


