CREATE PROCEDURE  stage.eeMapper.[sp_get_MapperNextYearSalaryValue]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper NextYearSalaries50 table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		04/11/2003
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	NYS.*
FROM	Persons50 AS P
		INNER JOIN NextYearSalaries50 AS NYS
			ON 	NYS.[mapJobsID]	=	P.[mapJobsID]
			AND	NYS.[PersonsID]	=	P.[PersonsID]
			-- AND		((ChangeFlag IS NULL) OR (ChangeFlag NOT IN ('I', 'U', 'P')))
			AND	(
					NYS.[ChangeFlag] IS NULL OR 
					NYS.[ChangeFlag] = 'S'
				)
			--		PersonsID will be updated when PersonsID record inserted onto Campus DB
			--		We should not have any record that PersonsID is NULL
			AND		NYS.[CampusPersonsID] IS NOT NULL
WHERE	P.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(P.[ChangeFlag], '')) 	!= 	'E'

ORDER BY	
		NYS.[PersonsID]


RETURN



go
dba.stagetodbo
go
