
-- Dependent coverage option is different from employee coverage option
SELECT 	d.EmployeeSSN, p.FirstName + ' ' + p.LastName AS 'Employee Name', 
		d.FirstName + ' ' + d.LastName AS 'Dependent Name', 
		prd.ProductName, 
		(SELECT OptionName
		FROM	camOptions
		WHERE	OptionsID = pc.OptionsID
		AND	EmployersID = e.EmployersID) AS 'Employee Option', 
		(SELECT OptionName
		FROM	camOptions
		WHERE	OptionsID = dc.OptionsID
		AND	EmployersID = e.EmployersID) AS 'Dependent Option'

FROM	BAFFInEmployeeCoverage AS pc 
			inner join camemployers as e on e.employerkey = cast(pc.mapemployersid as varchar)
			INNER JOIN BAFFInEmployees AS p ON pc.mapEmployersID = p.mapEmployersID
				AND pc.mapJobsID = p.mapJobsID
				AND p.SSN = pc.SSN
			INNER JOIN BAFFInDependents AS d ON pc.mapEmployersID = d.mapEmployersID
				AND pc.mapJobsID = d.mapJobsID
				AND pc.SSN = d.EmployeeSSN
			INNER JOIN BAFFInDependentCoverage AS dc ON d.mapEmployersID = dc.mapEmployersID
				AND d.mapJobsID = dc.mapJobsID
				AND d.DependentsID = dc.DependentsID
				AND pc.ProductsID = dc.ProductsID
			INNER JOIN camProducts AS prd ON e.EmployersID = prd.EmployersID
				AND prd.ProductsID = pc.ProductsID
			INNER JOIN camOptions AS o ON e.EmployersID = o.EmployersID
				AND o.OptionsID = pc.OptionsID

WHERE 	pc.mapEmployersID = 49
AND	pc.mapJobsID = 12
AND 	pc.OptionsID != dc.OptionsID

ORDER BY
	d.EmployeeSSN