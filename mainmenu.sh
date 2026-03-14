#!/bin/bash

# Function to initialize the Database directory
initialize_db() {
    if [ ! -d "./Database" ]; then
        mkdir ./Database
        echo "Database directory created"
    else
        echo "Database directory already exists"
    fi
}

# Function to create a database
create_database() {
    read -p "Enter database name: " db_name
    # Validate name with regex
    if [[ ! "$db_name" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
        echo "Error: Database name must start with a letter and contain only letters, numbers, or underscores"
        return
    fi
    db_name="./Database/$db_name"
    if [ -d "$db_name" ]; then
        echo "Database already exists"
    else
        mkdir "$db_name"
        echo "Database '$db_name' created"
    fi
}
# Function to list databases
list_databases() {
    echo "Available Databases:"
    ls -d ./Database/*/ | sed 's|./Database/||; s|/||'
}

# Function to drop a database
drop_database() {
    read -p "Enter the name of the database to drop: " dbname
    if [ -d "./Database/$dbname" ]; then
        rm -r "./Database/$dbname"
        echo "Database '$dbname' dropped successfully"
    else
        echo "Error: Database '$dbname' does not exist"
    fi
}

# Table Functions

# Function to create a table
create_table() {
    read -p "Enter database name to use: " db_name
    db_name="./Database/$db_name"

    if [ ! -d "$db_name" ]; then
        echo "Error: Database '$db_name' does not exist"
        return
    fi

    read -p "Enter table name: " table_name

    # Check if the table name is valid
    if [[ ! "$table_name" =~ ^[a-zA-Z][a-zA-Z0-9_]*$ ]]; then
        echo "Error: Table name must start with a letter and contain only letters, numbers, or underscores"
        return
    fi

    table_meta_file="$db_name/${table_name}_meta.txt"
    table_data_file="$db_name/${table_name}_data.txt"

    # Check if the table already exists
    if [ -f "$table_meta_file" ]; then
        echo "Error: Table '$table_name' already exists"
        return
    fi

    read -p "Enter number of columns: " num_columns

    # Ensure there is at least one column
    if (( num_columns < 1 )); then
        echo "Error: A table must have at least one column"
        return
    fi

    # Collect column definitions
    for ((i=1; i<=num_columns; i++)); do
        read -p "Enter column name: " col_name

        # Validate column name
        if [[ ! "$col_name" =~ ^[a-zA-Z][a-zA-Z0-9_]*$ ]]; then
            echo "Error: Column name '$col_name' must start with a letter and contain only letters, numbers, or underscores"
            return
        fi

        echo "Choose data type: "
        echo "1. int"
        echo "2. str"
        echo "3. float"
        echo "4. date"
        echo "5. bool"
        read -p "Enter data type (number): " data_type_num

        case $data_type_num in
            1) data_type="int" ;;
            2) data_type="str" ;;
            3) data_type="float" ;;
            4) data_type="date" ;;
            5) data_type="bool" ;;
            *)
                echo "Error: Invalid data type choice"
                return
                ;;
        esac

        # Automatically set the first column as the primary key
        if (( i == 1 )); then
            pk="PK"
            echo "Column '$col_name' is automatically set as the Primary Key"
        else
            pk=""
        fi

        echo "$col_name,$data_type,$pk" >> "$table_meta_file"
    done

    touch "$table_data_file"
    echo "Table '$table_name' created successfully"
}


# Function to list tables
list_tables() {
    read -p "Enter database name to use: " db_name
    db_name="./Database/$db_name"

    if [ ! -d "$db_name" ]; then
        echo "Error: Database '$db_name' does not existt"
        return
    fi
    echo "Available Tables in '$db_name':"
    ls "$db_name"/*_meta.txt 2>/dev/null | sed 's|.*/||; s|_meta.txt||'
}

# Function to drop a table
drop_table() {
    read -p "Enter database name to use: " db_name
    db_name="./Database/$db_name"

    if [ ! -d "$db_name" ]; then
        echo "Error: Database '$db_name' dos not exist"
        return
    fi
    read -p "Enter table name: " table_name
    meta_file="$db_name/${table_name}_meta.txt"
    data_file="$db_name/${table_name}_data.txt"
    
    if [ ! -f "$meta_file" ]; then
        echo "Table '$table_name' does not exist"
        return
    fi

    rm -f "$meta_file" "$data_file"
    echo "Table '$table_name' dropped successfully"
}

# Function to select from table
select_from_table() {
    read -p "Enter database name to use: " db_name
    db_name="./Database/$db_name"

    if [ ! -d "$db_name" ]; then
        echo "Error: Database '$db_name' does not exist"
        return
    fi
    read -p "Enter table name: " table_name
    meta_file="$db_name/${table_name}_meta.txt"
    data_file="$db_name/${table_name}_data.txt"

    if [ ! -f "$data_file" ]; then
        echo "Error: Table '$table_name' does not exis"
        return
    fi

    echo "Select Menu:"
    echo "1. Select all data"
    echo "2. Select specific row by line number"
    echo "3. Select columns"
    echo "4. Select rows based on a condition"
    read -p "Select an option: " select_choice

    case $select_choice in
        1)
            cat "$data_file"
            ;;
        2)
            read -p "Enter line number: " line_num
            sed -n "${line_num}p" "$data_file"
            ;;
        3)
            # Extract column names from the meta file
            col_names=($(awk -F, '{print $1}' "$meta_file"))
            echo "Available columns: ${col_names[@]}"
            
            # Enter column names (not numbers)
            read -p "Enter column names separated by commas (example, col1,col2): " cols

            # Convert column names to their field numbers
            field_numbers=()
            IFS=',' read -ra col_names_input <<< "$cols"
            for col_name in "${col_names_input[@]}"; do
                # Find the field number for the column name
                for i in "${!col_names[@]}"; do
                    if [[ "${col_names[$i]}" == "$col_name" ]]; then
                        field_numbers+=($((i+1)))  
                        break
                    fi
                done
            done

            # Create the cut command using the field numbets
            cut_command="cut -d, -f"
            cut_command+=$(IFS=, ; echo "${field_numbers[*]}")  # join field numbers with commas

            # Execute cut command
            eval "$cut_command" "$data_file"
            ;;
        4)
            # Extract column names from the meta file
            col_names=($(awk -F, '{print $1}' "$meta_file"))
            echo "Available columns: ${col_names[@]}"
            
            read -p "Enter condition (example, 'col1=1'): " condition
            
            # Extract the column name and the value from the condition
            if [[ "$condition" =~ ^([a-zA-Z0-9_]+)(=|>|<)([0-9]+|[a-zA-Z0-9_]+)$ ]]; then
                col_name="${BASH_REMATCH[1]}"
                operator="${BASH_REMATCH[2]}"
                value="${BASH_REMATCH[3]}"
                
                # Find the field number for the column name
                field_number=0
                for i in "${!col_names[@]}"; do
                    if [[ "${col_names[$i]}" == "$col_name" ]]; then
                        field_number=$((i+1)) 
                        break
                    fi
                done

                if [[ $field_number -eq 0 ]]; then
                    echo "Error: Column '$col_name' not found"
                    return
                fi

                # Apply the condition using awk
                if [[ "$operator" == "=" ]]; then
                    awk -F, -v col="$field_number" -v val="$value" '$col == val' "$data_file"
                elif [[ "$operator" == ">" ]]; then
                    awk -F, -v col="$field_number" -v val="$value" '$col > val' "$data_file"
                elif [[ "$operator" == "<" ]]; then
                    awk -F, -v col="$field_number" -v val="$value" '$col < val' "$data_file"
                else
                    echo "Invalid operator in condition"
                    return
                fi
            else
                echo "Error: Invalid condition format. Use 'column_name=1', 'column_name>1', or 'column_name<1'"
            fi
            ;;
        *)
            echo "Invalid choice"
            ;;
    esac
}


# Function to insert into table
insert_into_table() {
    read -p "Enter database name to use: " db_name
    db_name="./Database/$db_name"

    if [ ! -d "$db_name" ]; then
        echo "Error: Database '$db_name' does not exist"
        return
    fi
    read -p "Enter table name: " table_name
    meta_file="$db_name/${table_name}_meta.txt"
    data_file="$db_name/${table_name}_data.txt"

    if [ ! -f "$meta_file" ]; then
        echo "Error: Table '$table_name' not found"
        return
    fi

    # Read column defs from the meta file
    columns=($(cut -d',' -f1 "$meta_file"))
    data_types=($(cut -d',' -f2 "$meta_file"))
    pk_columns=($(cut -d',' -f3 "$meta_file"))

    # Get the primary key column(s)
    pk_column=$(awk -F',' '$3 == "PK" {print $1}' "$meta_file")

    # Ensure primary key is uniq amd enter its value only one timme
    if [ -n "$pk_column" ]; then
        echo "Checking if primary key '$pk_column' is unique"
        read -p "Enter value for primary key '$pk_column': " pk_value
        if grep -q "^$pk_value," "$data_file"; then
            echo "Error: Primary key value '$pk_value' already exists. It must be uniqu"
            return
        fi
    else
        echo "Error: No primary key column found"
        return
    fi

    # Collect values for each column
    values=()
    values+=("$pk_value")  # Add the primary key value first

    for ((i=1; i<${#columns[@]}; i++)); do
        col_name=${columns[$i]}
        col_type=${data_types[$i]}

        while true; do
            read -p "Enter value for $col_name ($col_type): " value

            # Check if the value matches the required data type
            case $col_type in
                "int")
                    if ! [[ "$value" =~ ^-?[0-9]+$ ]]; then
                        echo "Error: Value for $col_name must be an integer"
                        continue
                    fi
                    ;;
                "str")
                    if ! [[ "$value" =~ ^[a-zA-Z0-9_[:space:]]+$ ]]; then
                        echo "Error: Value for $col_name must be a string (letters, numbers, or spaces"
                        continue
                    fi
                    ;;
                "float")
                    if ! [[ "$value" =~ ^-?[0-9]+(\.[0-9]+)?$ ]]; then
                        echo "Error: Value for $col_name must be a float (exam[le]), 1.23)"
                        continue
                    fi
                    ;;
                "date")
                    if ! [[ "$value" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
                        echo "Error: Value for $col_name must be a valid date (YYYY-MM-DD)"
                        continue
                    fi
                    ;;
                "bool")
                    if ! [[ "$value" =~ ^(true|false)$ ]]; then
                        echo "Error: Value for $col_name must be 'true' or 'false'"
                        continue
                    fi
                    ;;
                *)
                    echo "Error: Invalid data type"
                    continue
                    ;;
            esac
            # If the value is valid, break the loop
            break
        done

        values+=("$value")
    done

    # Append the values to the data file
    echo "${values[@]}" | tr ' ' ',' >> "$data_file"
    echo "Data inserted into table '$table_name'"
}

# Function to delete from table

delete_from_table() {
    read -p "Enter database name to use: " db_name
    db_name="./Database/$db_name"

    if [ ! -d "$db_name" ]; then
        echo "Error: Database '$db_name' does not exist"
        return
    fi
    read -p "Enter table name: " table_name
    meta_file="$db_name/${table_name}_meta.txt"
    data_file="$db_name/${table_name}_data.txt"

    if [ ! -f "$data_file" ]; then
        echo "Error: Table '$table_name' does not exist"
        return
    fi

    echo "Delete Menu:"
    echo "1. Delete all data from table"
    echo "2. Delete specific rows based on condition"
    read -p "Select an option: " delete_choice

    case $delete_choice in
        1)
            > "$data_file"  # Clear all data in the file without deletng the table
            echo "All data deleted from table '$table_name'"
            ;;
        2)
            read -p "Enter condition (example, 'col1=1' or 'col1>10'): " condition

            # Extract column name, operator, and value from the condition
            if [[ "$condition" =~ ^([a-zA-Z0-9_]+)(=|>|<)([0-9]+|[a-zA-Z0-9_]+)$ ]]; then
                col_name="${BASH_REMATCH[1]}"
                operator="${BASH_REMATCH[2]}"
                value="${BASH_REMATCH[3]}"
                
                # Find the field number for the column name
                col_names=($(awk -F, '{print $1}' "$meta_file"))  # Get column names from the meta file
                field_number=0
                for i in "${!col_names[@]}"; do
                    if [[ "${col_names[$i]}" == "$col_name" ]]; then
                        field_number=$((i+1))  # Field number is 1-based
                        break
                    fi
                done

                if [[ $field_number -eq 0 ]]; then
                    echo "Error: Column '$col_name' not found"
                    return
                fi

                # Apply the condition using awk to filter the rows and delete the matching ones
                if [[ "$operator" == "=" ]]; then
                    awk -F, -v col="$field_number" -v val="$value" '$col != val' "$data_file" > temp && mv temp "$data_file"
                elif [[ "$operator" == ">" ]]; then
                    awk -F, -v col="$field_number" -v val="$value" '$col <= val' "$data_file" > temp && mv temp "$data_file"
                elif [[ "$operator" == "<" ]]; then
                    awk -F, -v col="$field_number" -v val="$value" '$col >= val' "$data_file" > temp && mv temp "$data_file"
                else
                    echo "Invalid operator in condition"
                    return
                fi
                echo "Rows deleted based on condition '$condition' in table '$table_name'"
            else
                echo "Error: Invalid condition format. Use 'column_name=1', 'column_name>1', or 'column_name<1'"
            fi
            ;;
        *)
            echo "Invalid choice"
            ;;
    esac
}

# Function to update table
update_table() {
    read -p "Enter database name to use: " db_name
    db_name="./Database/$db_name"

    if [ ! -d "$db_name" ]; then
        echo "Error: Database '$db_name' does not exist"
        return
    fi

    read -p "Enter table name: " table_name
    meta_file="$db_name/${table_name}_meta.txt"
    data_file="$db_name/${table_name}_data.txt"

    if [ ! -f "$meta_file" ]; then
        echo "Error: Table '$table_name' not found"
        return
    fi

    # Read column definitions from the meta file
    columns=($(cut -d',' -f1 "$meta_file"))
    data_types=($(cut -d',' -f2 "$meta_file"))
    pk_columns=($(cut -d',' -f3 "$meta_file"))

    # Display column names
    echo "Columns in table '$table_name':"
    for ((i=0; i<${#columns[@]}; i++)); do
        echo "$((i+1)). ${columns[$i]}"
    done

    # Check if the primary key is one of the columns
    pk_column_index=-1
    for ((i=0; i<${#pk_columns[@]}; i++)); do
        if [[ "${pk_columns[$i]}" == "PK" ]]; then
            pk_column_index=$i
            break
        fi
    done

    # Ask user for column to update and the new value
    read -p "Enter column number to update: " col_num
    if [[ ! "$col_num" =~ ^[0-9]+$ ]] || [ "$col_num" -le 0 ] || [ "$col_num" -gt "${#columns[@]}" ]; then
        echo "Error: Invalid column number"
        return
    fi

    read -p "Enter the new value for ${columns[$col_num-1]}: " new_value
    # Ensure the new value matches the expected data type
    col_type="${data_types[$col_num-1]}"
    
    case $col_type in
        "int")
            if ! [[ "$new_value" =~ ^-?[0-9]+$ ]]; then
                echo "Error: Value must be an integer"
                return
            fi
            ;;
        "str")
            if ! [[ "$new_value" =~ ^[a-zA-Z0-9_[:space:]]+$ ]]; then
                echo "Error: Value must be a string"
                return
            fi
            ;;
        "float")
            if ! [[ "$new_value" =~ ^-?[0-9]+(\.[0-9]+)?$ ]]; then
                echo "Error: Value must be a float"
                return
            fi
            ;;
        "date")
            if ! [[ "$new_value" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
                echo "Error: Value must be a valid date (YYYY-MM-DD)"
                return
            fi
            ;;
        "bool")
            if ! [[ "$new_value" =~ ^(true|false)$ ]]; then
                echo "Error: Value must be 'true' or 'false'"
                return
            fi
            ;;
        *)
            echo "Error: Invalid data type"
            return
            ;;
    esac

    # Ask for the condition (example, primary key value)
    read -p "Enter condition for rows to update (exampl, 'col2=2'): " condition

    # Extract the column name and value from the condition
    condition_column=$(echo "$condition" | cut -d'=' -f1)
    condition_value=$(echo "$condition" | cut -d'=' -f2)

    # Find column index of the condition column
    col_index=-1
    for ((i=0; i<${#columns[@]}; i++)); do
        if [[ "${columns[$i]}" == "$condition_column" ]]; then
            col_index=$((i+1))
            break
        fi
    done

    if [ "$col_index" -eq -1 ]; then
        echo "Error: Column '$condition_column' not found"
        return
    fi

    # Check if the primary key already exists in the table (to avoid setting PK to an existing value)
    if [[ $col_num -eq $((pk_column_index + 1)) ]]; then
        # Ensure the primary key does not conflict with existing PK values
        if grep -q "^$new_value" "$data_file"; then
            echo "Error: The primary key value '$new_value' already exists. PK values must be unique"
            return
        fi
    fi

    # Update the rows in the data file based on condition
    awk -F, -v col=$col_num -v value="$new_value" -v cond_col=$col_index -v cond_value="$condition_value" 'BEGIN {OFS=FS} {
        if ($cond_col == cond_value) {
            $col = value
        }
        print $0
    }' "$data_file" > temp && mv temp "$data_file"
    
    echo "Table '$table_name' updated"
}

# Database connection function with table menu
connect_database() {
    read -p "Enter the name of the database to connect to: " db_name
    db_name="./Database/$db_name"
    if [ -d "$db_name" ]; then
        echo "Connected to database '$db_name'"
        
        # Table management menu
        while true; do
            echo "Table Menu:"
            echo "1. Create Table"
            echo "2. List Tables"
            echo "3. Drop Table"
            echo "4. Insert into Table"
            echo "5. Select From Table"
            echo "6. Delete From Table"
            echo "7. Update Table"
            echo "8. Back to Main Menu"

            read -p "Select an option: " table_choice
            case $table_choice in
                1) create_table ;;
                2) list_tables ;;
                3) drop_table ;;
                4) insert_into_table ;;
                5) select_from_table ;;
                6) delete_from_table ;;
                7) update_table ;;
                8) break ;;
                *) echo "Invalid option. Please try again" ;;
            esac
        done
    else
        echo "Error: Database '$db_name' does not exist"
    fi
}

# Main menu loop
initialize_db
while true; do
    echo "Main Menu:"
    echo "1. Create Database"
    echo "2. List Databases"
    echo "3. Drop Database"
    echo "4. Connect to Database"
    echo "5. Exit"

    read -p "Select an option: " choice
    case $choice in
        1) create_database ;;
        2) list_databases ;;
        3) drop_database ;;
        4) connect_database ;;
        5) echo "Exit,Thank you"; break ;;
        *) echo "Invalid option. Please try again" ;;
    esac
done