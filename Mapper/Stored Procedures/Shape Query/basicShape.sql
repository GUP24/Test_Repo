SHAPE	
	{
	SELECT 	* 
	FROM 	DataOutBAFFEmployees
	}  AS DataOutBAFFEmployees 
	APPEND 
		(
			{
			SELECT 	* 
			FROM 	DataOutBAFFCOBCoverage
			}  AS DataOutBAFFCOBCoverage 
			RELATE 
				'mapJobsID' TO 'mapJobsID',
				'MapperID' TO 'MapperID'
		) AS DataOutBAFFCOBCoverage,
		(
			( 
				SHAPE 
					{
					SELECT 	* 
					FROM 	DataOutBAFFEmployeeCoverage
					}  AS DataOutBAFFEmployeeCoverage 
					APPEND 
						(
							{
							SELECT 	* 
							FROM 	DataOutBAFFEmployeeTerminationCoverage
							}  AS DataOutBAFFEmployeeTerminationCoverage 
							RELATE 
								'mapJobsID' TO 'mapJobsID',
								'MapperID' TO 'MapperID'
						) AS DataOutBAFFEmployeeTerminationCoverage,
						(
							{
							SELECT 	* 
							FROM 	DataOutBAFFEmployeePendingCoverage
							}  AS DataOutBAFFEmployeePendingCoverage 
							RELATE 
								'mapJobsID' TO 'mapJobsID',
								'MapperID' TO 'MapperID',
								'ProductsID' TO 'ProductsID'
						) AS DataOutBAFFEmployeePendingCoverage
			) AS DataOutBAFFEmployeeCoverage 
			RELATE 
				'mapJobsID' TO 'mapJobsID',
				'MapperID' TO 'MapperID'
		) AS DataOutBAFFEmployeeCoverage