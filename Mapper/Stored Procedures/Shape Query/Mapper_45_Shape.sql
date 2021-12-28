SHAPE 
 	{
 	SELECT 	* 
 	FROM 	DataOutBAFFEmployees
 	WHERE	mapJobsID = @intJobsID
 	}  AS BAFFEmployees 
 		APPEND 
 			(
 				{
 				SELECT 	* 
 				FROM 	DataOutBAFFSalaryIllustration
 				WHERE	mapJobsID = @intJobsID
 				}  AS DataOutBAFFSalaryIllustration 
 				RELATE 
 					'mapJobsID' TO 'mapJobsID',
 					'MapperID' TO 'MapperID'
 			) AS DataOutBAFFSalaryIllustration,
 			(
 				{
 				SELECT 	* 
 				FROM 	DataOutBAFFCOBCoverage
 				WHERE	mapJobsID = @intJobsID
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
 						WHERE	mapJobsID = @intJobsID
 						}  AS DataOutBAFFEmployeeCoverage 
 						APPEND 
 							(
 								{
 								SELECT 	* 
 								FROM 	DataOutBAFFEmployeeTerminationCoverage
 								WHERE	mapJobsID = @intJobsID
 								}  AS DataOutBAFFEmployeeTerminationCoverage 
 								RELATE 
 									'mapJobsID' TO 'mapJobsID',
 									'MapperID' TO 'MapperID',
 									'ProductsID' TO 'ProductsID'
 							) AS DataOutBAFFEmployeeTerminationCoverage,
 							(
 								{
 								SELECT 	* 
 								FROM 	DataOutBAFFEmployeePendingCoverage
 								WHERE	mapJobsID = @intJobsID
 								}  AS DataOutBAFFEmployeePendingCoverage 
 								RELATE 
 									'mapJobsID' TO 'mapJobsID',
 									'MapperID' TO 'MapperID',
 									'ProductsID' TO 'ProductsID'
 							) AS DataOutBAFFEmployeePendingCoverage
 				) AS DataOutBAFFEmployeePendingCoverage 
 				RELATE 
 					'mapJobsID' TO 'mapJobsID',
 					'MapperID' TO 'MapperID'
 			) AS DataOutBAFFEmployeeCoverage,
 			(
 				( 
 					SHAPE 
 						{
 						SELECT 	* 
 						FROM 	DataOutBAFFDependents
 						WHERE	mapJobsID = @intJobsID
 						}  AS DataOutBAFFDependents 
 						APPEND 
 							(
 								( 
 									SHAPE 
 										{
 										SELECT 	* 
 										FROM 	DataOutBAFFDependentCoverage
 										WHERE	mapJobsID = @intJobsID
 										}  AS DataOutBAFFDependentCoverage 
 										APPEND 
 											(
 												{
 												SELECT 	* 
 												FROM 	DataOutBAFFDependentTerminationCoverage
 												WHERE	mapJobsID = @intJobsID
 												}  AS DataOutBAFFDependentTerminationCoverage 
 												RELATE 
 													'mapJobsID' TO 'mapJobsID',
 													'MapperID' TO 'MapperID'
 											) AS DataOutBAFFDependentTerminationCoverage) 
 										AS DataOutBAFFDependentCoverage 
 										RELATE 
 											'mapJobsID' TO 'mapJobsID',
 											'MapperID' TO 'MapperID'
 								) AS DataOutBAFFDependentCoverage,
 							(
 								{
 								SELECT 	* 
 								FROM 	DataOutBAFFBeneficiaryCoveragePercents
 								WHERE	mapJobsID = @intJobsID
 								}  AS DataOutBAFFBeneficiaryCoveragePercents 
 								RELATE 
 									'mapJobsID' TO 'mapJobsID',
 									'MapperID' TO 'MapperID'
 							) AS DataOutBAFFBeneficiaryCoveragePercents,
 							(
 								{
 								SELECT 	* 
 								FROM 	DataOutBAFFDependentAdditionalInfo
 								WHERE	mapJobsID = @intJobsID
 								}  AS DataOutBAFFDependentAdditionalInfo 
 								RELATE 
 									'mapJobsID' TO 'mapJobsID',
 									'MapperID' TO 'MapperID'
 							) AS DataOutBAFFDependentAdditionalInfo) 
 					AS DataOutBAFFDependents 
 					RELATE 
 						'mapJobsID' TO 'mapJobsID',
 						'PersonsMapperID' TO 'PersonsMapperID'
 			) AS DataOutBAFFDependents