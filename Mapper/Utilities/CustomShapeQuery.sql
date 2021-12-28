SHAPE 
{SELECT 	* 
	FROM 	DataOutBAFF11Employees 
	WHERE 	mapEmployersID=@intEmployersID 
	and 	mapJobsID=@intJobsID 
	ORDER BY SSN, LastName, FirstName
	}  	AS rsEmployees 
	APPEND 
	(
		{SELECT 	* 
			FROM 	DataOutBAFF11EmployeeCoverage 
			WHERE 	mapEmployersID=@intEmployersID 
			AND 	mapJobsID=@intJobsID 
			ORDER BY CAST(ProductsID AS int), SSN
			}  AS DataOutBAFF11EmployeeCoverage 
				RELATE 'SSN' TO 'SSN', 'mapJobsID' TO 'mapJobsID'
		) AS DataOutBAFF11EmployeeCoverage,
	(
		{SELECT 	* 
			FROM 	DataOutBAFF11EmployeePendingCoverage 
			WHERE 	mapEmployersID=@intEmployersID 
			AND 	mapJobsID=@intJobsID 
			ORDER BY CAST(ProductsID AS int), SSN
			}  AS DataOutBAFF11EmployeePendingCoverage 
			RELATE 'SSN' TO 'SSN','mapJobsID' TO 'mapJobsID'
		) AS DataOutBAFF11EmployeePendingCoverage,
	(
		{SELECT 	* 
			FROM 	DataOutBAFF11EmployeeTerminationCoverage 
			WHERE 	mapEmployersID=@intEmployersID 
			AND 	mapJobsID=@intJobsID 
			ORDER BY CAST(ProductsID AS int), SSN
			}  AS DataOutBAFF11EmployeeTerminationCoverage 
			RELATE 'SSN' TO 'SSN','mapJobsID' TO 'mapJobsID'
		) AS DataOutBAFF11EmployeeTerminationCoverage,
	(
		( SHAPE 
			{SELECT 	* 
				FROM 	DataOutBAFF11Dependents 
				WHERE 	mapEmployersID=@intEmployersID 
				AND 	mapJobsID=@intJobsID 
				ORDER BY DependentsID, EmployeeSSN
				}  AS DataOutBAFF11Dependents 
				APPEND 
				(
					{SELECT 	* 
						FROM 	DataOutBAFF11DependentCoverage 
						WHERE 	mapEmployersID=@intEmployersID 
						AND 	mapJobsID=@intJobsID 
						ORDER BY CAST(ProductsID AS int)
						}  AS DataOutBAFF11DependentCoverage 
						RELATE 'DependentsID' TO 'DependentsID' , 'mapJobsID' TO 'mapJobsID'
					) AS DataOutBAFF11DependentCoverage,
				(
					{SELECT 	* 
						FROM 	DataOutBAFF11BeneficiaryCoveragePercents 
						WHERE 	mapEmployersID=@intEmployersID 
						AND 	mapJobsID=@intJobsID 
						ORDER BY DependentsID
						}  AS DataOutBAFF11BeneficiaryCoveragePercents 
						RELATE 'DependentsID' TO 'DependentsID', 'mapJobsID' TO 'mapJobsID'
					) AS DataOutBAFF11BeneficiaryCoveragePercents,
				(
					{SELECT 	* 
						FROM 	DataOutBAFF11DependentTerminationCoverage 
						WHERE 	mapEmployersID=@intEmployersID 
						AND 	mapJobsID=@intJobsID 
						ORDER BY CAST(ProductsID AS int)
						}  AS DataOutBAFF11DependentTerminationCoverage 
						RELATE 'DependentsID' TO 'DependentsID', 'mapJobsID' TO 'mapJobsID'
					) AS DataOutBAFF11DependentTerminationCoverage
			) AS DataOutBAFF11Dependents 
			RELATE 'SSN' TO 'EmployeeSSN', 'mapJobsID' TO 'mapJobsID'
		) AS DataOutBAFF11Dependents