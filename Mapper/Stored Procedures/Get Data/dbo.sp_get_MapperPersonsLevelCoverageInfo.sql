SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPersonsLevelCoverageInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperPersonsLevelCoverageInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperPersonsLevelCoverageInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperPersonsLevelCoverageInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper PersonCoverage table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		04/01/2003
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
			R. Collins	Modified	06/26/2006	
			Corrected join using pc.[CampusPersonsID] = P.[CampusPersonsID] instead of pc.[PersonsID] = P.[PersonsID]
*******************************************************************/

AS

SET NOCOUNT ON

SELECT 	Distinct pc.*
FROM	Persons50 AS p 
		INNER JOIN PersonsLevelCoverage50 AS pc 
			ON 	pc.[mapJobsID] 	= 	p.[mapJobsID]
			AND pc.[CampusPersonsID] 	= 	p.[CampusPersonsID]
			AND		(
						pc.[ChangeFlag] IS NULL OR 
						pc.[ChangeFlag] = 'S'
					)
			--		CampusPersonsID will be updated when Dependent record inserted onto Campus DB
			--		We should not have any record that CampusPersonsID is NULL
			AND		pc.[CampusPersonsID] IS NOT NULL
		INNER JOIN camEmployers AS e 
			ON e.[EmployerKey] 	= 	CAST(p.mapEmployersID AS varchar)
WHERE	p.[mapJobsID] = @intMapJobID
-- AND		((pc.ChangeFlag IS NULL) OR (pc.ChangeFlag NOT IN ('I', 'U')))
AND	UPPER(ISNULL(p.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		pc.[PersonsCoverageID]


RETURN






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

