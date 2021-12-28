SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperNextYearSalaryValue    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperNextYearSalaryValue]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperNextYearSalaryValue]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperNextYearSalaryValue]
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


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
