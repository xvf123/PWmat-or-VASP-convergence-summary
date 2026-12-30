#!/bin/bash
#echo "dir	Etot	Fermi	times"
#SECONDS=0
start=$(date +%s.%N)

AA=${1:-}


dirs=(*$AA*/)

if [ ${#dirs[@]} -eq 0 ] || [ ! -d "${dirs[0]}" ]; then
	echo "NOT FOUND '*${AA}*/'!!! "
	exit 0
fi



outk=("#WORKDIR ENERGY/GCE FERMI N_ELE TIME STEPS CONVERGENCE(dE)")
for dir in "${dirs[@]}"; do

	last_line='NaN'
	times='NaN'
	fermi='NaN'
	conv='NaN'
	E_err='NaN'
	endre='NaN'
	N_ele='NaN'
	step='NaN'


	if [ -f "${dir}INCAR" ] && [ -f "${dir}OUTCAR" ]; then  # -----------------VASP
		last_line='NaN'
		fermi='NaN'
		times='NaN'
		conv='NaN'
		E_err='NaN'
		endre='NaN'
		N_ele='NaN'
		step='NaN'


		OUTCARtailc=$(tail -n 2000 "${dir}OUTCAR" | tac)
		fermi=$(echo "$OUTCARtailc" | awk '/E-fermi/ {print $3; exit}') #2508

		if l=$(tail -4 "${dir}OSZICAR" | grep -m1 CPM-ion); then
			last_line=$(tail -4 "${dir}OSZICAR" | grep 'CPM-ion' | awk '{print $11}')
			N_ele=$(tail -4 "${dir}OSZICAR" | grep 'CPM-ion' | awk '{print $5}')
			fermi=$(tail -4 "${dir}OSZICAR" | grep 'CPM-ion' | awk '{print $7}')
		else
			last_line=$(echo "$OUTCARtailc" | awk '/energy\(sigma->0\)/ {print $7; exit}') #1101
			N_ele=$(echo "$OUTCARtailc" | grep 'number of electron ' | awk '{print $4; exit}')
		fi
		
		conv=$(tail "${dir}OSZICAR" | grep 'F=' | tail -1)
		step=$(echo "$conv" | awk '{print $1}')
		dE=$(echo "$conv" | awk '{print $8}' | sed 's/=//')



		if echo "$OUTCARtailc" | grep -q 'Elapsed time'; then
			#N_ele=$(echo "$OUTCARtailc" | grep 'number of electron ' | awk '{print $4; exit}') #1168
			N_val=$(grep -m 1 'number of electron ' "${dir}OUTCAR" | awk '{print $4}' ) #1706
			N_ele=$(echo "${N_ele} ${N_val}" | awk '{printf "%.5f", $1-$2}')
			times=$(echo "$OUTCARtailc" | grep 'Elapsed time' |awk '{print $4}')
		fi


	elif [ -f "${dir}REPORT" ]; then # ------------PWMAT

		last_line='NaN'
		fermi='NaN'
		times='NaN'
		conv='NaN'
		E_err='NaN'
		endre='NaN'
		N_ele='NaN'
		step='NaN'

		if tail -1 "${dir}REPORT" | grep -q 'computation time'; then
			times=$(tail -n 1 "${dir}REPORT" | grep 'time' | awk '{print $5}')
		fi


		#echo "e RE"
		last_line=$( grep 'E_tot(eV)' "${dir}REPORT"  | tail -n 1 | awk '{print $3}')
		dE=$( grep 'E_tot(eV)' "${dir}REPORT"  | tail -n 1 | awk '{print $4}')

		if [ -f "${dir}fort.22" ]; then
			N_ele=$(grep 'totNel_987' "${dir}REPORT" | tail -1 | sed 's/=//' | awk '{print $2}')
		else
			N_ele=$(grep 'NUM_ELECTRON' "${dir}REPORT" | sed 's/=//' | awk '{print $2; exit}')
		fi

		if [ -f "${dir}RELAXSTEPS" ]; then
			step=$(grep 'END' "${dir}RELAXSTEPS" | tail -1 | awk '{print $2}')
		else
			step=$(grep 'iter' "${dir}REPORT" | tail -1 | awk '{print $2}')
		fi

		if [ -f "${dir}OUT.FERMI" ]; then
			fermi=$(head -n 1 "${dir}OUT.FERMI" | awk '{print $4}')
		else
			fermi=$(grep 'Ef(eV)' "${dir}REPORT" | tail -1 | sed 's/=//' | awk '{print $2; exit}')
		fi

	fi

	# check number
	read -r fermi last_line N_ele times step dE <<< $(
	echo "$fermi $last_line $N_ele $times $step $dE" |
		awk '{
	for (i=1; i<=NF; i++) {
		if ($i == $i+0) printf $i " "; else printf "NaN "
		}
	}'
	)


	outk+=("$dir $last_line $fermi $N_ele $times $step $dE")



	#output=`echo -e "${output}\n${outk}"`  
done

#echo "$output" | column -t
printf "%s\n" "${outk[@]}" | column -t

#duration=$SECONDS
	end=$(date +%s.%N)
	elapsed=$(echo "$end - $start" | bc)
	printf "#Time: %.4f\n" "$elapsed"



