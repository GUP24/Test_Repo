CREATE PROCEDURE  stage.eeMapper.[sp_get_MapperDepAddInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper Persons table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/19/2002
			Hung Bui	Modified	03/14/2003	5.0
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	DAI.*
FROM	Dependents50 AS D
		INNER JOIN DependentsAdditionalInfo50 AS DAI
			ON	DAI.[mapJobsID]		=	D.[mapJobsID]
			AND	DAI.[DependentsID]	= 	D.[DependentsID]
			-- AND		((bp.ChangeFlag IS NULL) OR (bp.ChangeFlag NOT IN ('I', 'U')))
			AND		(
						DAI.[ChangeFlag] IS NULL OR 
						DAI.[ChangeFlag] = 'S'
					)
			--		CampusDependentsID will be updated when Dependent record inserted onto Campus DB
			--		We should not have any record that CampusDependentsID is NULL
			AND		DAI.[CampusDependentsID] IS NOT NULL
WHERE	D.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(D.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		DAI.[DependentsID]


RETURN



go
dba.stagetodbo
go
