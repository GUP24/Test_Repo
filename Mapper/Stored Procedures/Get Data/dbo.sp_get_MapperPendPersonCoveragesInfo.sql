SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPendPersonCoveragesInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperPendPersonCoveragesInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperPendPersonCoveragesInfo]
GO


CREATE PROCEDURE [dbo].[sp_get_MapperPendPersonCoveragesInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper PendingPersCoverage table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		01/04/2002
			Hung Bui	Modified	05/09/2002	Added code for 4.0
			Hung Bui	Modified	07/25/2002	Clean up for 4.5 Release
			Hung Bui	Modified	03/20/2003	Clean up for 5.0 Release
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
*******************************************************************/

AS

SET NOCOUNT ON

SELECT 	ppc.*
FROM	Persons50 AS p 
		INNER JOIN AppPersonCoverage50 AS apc 
			ON 	apc.[mapJobsID] 			= 	p.[mapJobsID]
			AND apc.[PersonsID] 			= 	p.[PersonsID]
			AND	apc.[CampusPersonsID] IS NOT NULL
		INNER JOIN PendingPersCoverage50 AS ppc 
			ON 	ppc.[mapJobsID] 			= 	apc.[mapJobsID]
			AND ppc.[PersonsCoverageID] 	= 	apc.[PersonsCoverageID]
			-- AND		((ppc.ChangeFlag IS NULL) OR (ppc.ChangeFlag NOT IN ('I', 'U')))
			AND		(
						ppc.[ChangeFlag] IS NULL OR 
						ppc.[ChangeFlag] = 'S'
					)
			--		CampusPersonsID will be updated when Person record inserted onto Campus DB
			--		We should not have any record that CampusPersonsID is NULL
			AND		ppc.[CampusPersonsID] IS NOT NULL
WHERE	p.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(p.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		ppc.[PersonsCoverageID]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

