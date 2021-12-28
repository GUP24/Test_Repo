SELECT	
		P.[SSN] 			AS 'EE SSN',
		P.[FirstName] 		AS 'EE First Name',
		P.[LastName] 		AS 'EE Last Name',
		P.[MiddleName] 		AS 'EE Middle Name',
		P.[DateOfBirth] 	AS 'EE Date of Birth',
		P.[HireDate] 		AS 'EE Date of Hire',
		P.[TerminationDate] AS 'EE Date of Termination',
		Pay.[NbOfPayChecks] AS 'Number of Paychecks per year',
		P.[Address] 		AS 'Address 1',
		P.[Address2] 		AS 'Address 2',
		P.[City] 			AS 'City',
		P.[State] 			AS 'State',
		P.[Zip] 			AS 'Zip',
		P.[HomePhone] 		AS 'Phone',
		PROD.[ProductName] 	AS 'Benefit Type',
		PC.[PayPeriodCostPre] 	AS 'Pretax Per Pay Period Contribution Amount',
		PC.[GoalAmount] 		AS 'Annual Contribution Amount',
		PC.[CoverageBeginDate] 	AS 'Coverage Begin Date',
		PC.[CoverageChangeDate] 	AS 'Coverage Change Date',
		PC.[CoverageEndDate] 	AS 'Coverage End Date'
FROM	Persons AS P
		INNER JOIN Employers 		AS E 	ON 	E.[EmployersID] 	= P.[EmployersID]
		INNER JOIN PersonCoverage 	AS PC 	ON 	PC.[EmployersID] 	= P.[EmployersID]
											AND PC.[PersonsID] 		= P.[PersonsID]
		INNER JOIN Products 		AS PROD ON 	PROD.[EmployersID] 	= E.[EmployersID]
											AND PROD.[ProductsID] 	= PC.[ProductsID]
											AND PROD.[EmployerKey] 	IN ('19', '20')
		INNER JOIN Options 			AS OPT 	ON 	OPT.[EmployersID] 	= E.[EmployersID]
											AND OPT.[ProductsID] 	= PC.[ProductsID]
											AND OPT.[OptionsID] 	= PC.[OptionsID]
											AND OPT.[EmployerKey] 	= '1'
		INNER JOIN PayCycle			AS Pay	ON	Pay.[EmployersID]	= P.[EmployersID]
											AND	Pay.[PayCycleID]	= P.[PayCycleID]
WHERE	E.[EmployerKey] = '954'
ORDER BY
		P.[SSN]
