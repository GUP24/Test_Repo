SELECT  'Name' = P.FirstName + ' ' + P.LastName,
		'SSN' = P.SSN,
		'Location' = 
			CASE 
				WHEN EL.[EmployerKey] = 'K59' AND OFV2.[EmployerKey] != '50' 	THEN 'MVB'
				WHEN EL.[EmployerKey] = 'K59' AND OFV2.[EmployerKey] = '50' 	THEN 'SFO'
				WHEN EL.[EmployerKey] = '3CX' 									THEN 'ASL'
				WHEN EL.[EmployerKey] = '3CY' 									THEN 'MID'
				WHEN EL.[EmployerKey] = '3DA' AND OFV2.[EmployerKey] = '12' 	THEN 'CNY'
				WHEN EL.[EmployerKey] = '3DA' AND OFV2.[EmployerKey] = '16' 	THEN 'CBO'
				WHEN EL.[EmployerKey] = '3DA' AND OFV2.[EmployerKey] = '13' 	THEN 'CWI'
				WHEN EL.[EmployerKey] = '3DA' AND OFV2.[EmployerKey] = '15' 	THEN 'CIR'
				WHEN EL.[EmployerKey] = '3DB' 									THEN 'DEV'
				WHEN EL.[EmployerKey] = '3CZ' 									THEN 'MER'
				ELSE NULL		
			END
FROM 	Persons P
		JOIN PersonOrgValue AS POV 		ON 	POV.[PersonsID] 			= P.[PersonsID  ]
		JOIN OrgFieldsValues AS OFV2 	ON 	POV.[OrgField2ID] 			= OFV2.[OrgFieldID]
		JOIN EmployersLocation AS EL 	ON 	EL.[EmployersID] 			= P.[EmployersID]
										AND	EL.[EmployersLocationID] 	= P.[EmployersLocationID]
WHERE 	P.[EmployersID] = 45
AND 	P.[PersonsID] IN 
		(
			SELECT 	DISTINCT 
					PC.PersonsID
			FROM 	PersonCoverage PC
					JOIN Products PR ON PC.EmployersID = PR.EmployersID AND PC.ProductsID = PR.ProductsID
					JOIN Options O ON PC.EmployersID = O.EmployersID AND PR.ProductsID = O.ProductsID
			WHERE 	PC.EmployersID = 45
			AND 	PR.EmployerKey = 29
			AND 	O.EmployerKey = 1
			AND 	(PC.CoverageEndDate IS NULL OR PC.CoverageEndDate >= GETDATE())

			UNION ALL -----------------------------------------------

			SELECT 	DISTINCT 
					APC.PersonsID
			FROM 	AppPersonCoverage APC
					JOIN Products PR ON APC.EmployersID = PR.EmployersID AND APC.ProductsID = PR.ProductsID
					JOIN Options O ON APC.EmployersID = O.EmployersID AND PR.ProductsID = O.ProductsID
			WHERE 	APC.EmployersID = 45
			AND 	PR.EmployerKey = 29
			AND 	O.EmployerKey = 1
			AND 	DATEDIFF(d, GETDATE(), APC.CoverageChangeDate) <= 30
		)
--AND P.eePersonStatusID = 14
ORDER BY 2