SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPersonCoveragesInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperPersonCoveragesInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperPersonCoveragesInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperPersonCoveragesInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper PersonCoverage table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui			Created		07/30/2001
			Hung Bui			Modified	05/09/2002	Added code for 4.0
			Hung Bui			Modified	07/25/2002	Clean up for 4.5 Release
			Hung Bui			Modified	03/14/2003	Clean up for 5.0 Release
			Thuy Bui			Modified	07/15/2004	Pull record with change flag = null or = 'S'
			Richard Collins		Modified	10/04/2004	Pull record with change flag = null or = 'S' or 'F' for Flex Credits TD #250 (BAEDI)
			R. Collins			Modified	06/26/2006	TD #1379
			Corrected join using pc.[CampusPersonsID] = P.[CampusPersonsID] instead of pc.[PersonsID] = P.[PersonsID] 
*******************************************************************/

AS

SET NOCOUNT ON

SELECT 	Distinct pc.*
FROM	Persons50 AS p 
		INNER JOIN AppPersonCoverage50 AS pc 
			ON 	pc.[mapJobsID] 	= 	p.[mapJobsID]
			AND pc.[CampusPersonsID] 	= 	p.[CampusPersonsID]
			-- AND		((pc.ChangeFlag IS NULL) OR (pc.ChangeFlag NOT IN ('I', 'U')))
			AND	(
					pc.[ChangeFlag] IS NULL OR 
					pc.[ChangeFlag] = 'S' OR
					pc.[ChangeFlag] = 'F' 
				)
			--		CampusPersonsID will be updated when Persons record inserted onto Campus DB
			--		We should not have any record that CampusPersonsID is NULL
			AND		pc.[CampusPersonsID] IS NOT NULL
WHERE	p.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(p.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		pc.[PersonsCoverageID]


RETURN






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

