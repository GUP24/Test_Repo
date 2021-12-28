SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPersonCOBCoverageInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperPersonCOBCoverageInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperPersonCOBCoverageInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperPersonCOBCoverageInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper PersonCOBCoverage50 table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/19/2002
			Hung Bui	Modified	03/14/2003	5.0
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
			R. Collins	Modified	06/26/2006	TD #1379
			Corrected join using PCOB.[CampusPersonsID] = P.[CampusPersonsID] instead of PCOB.[PersonsID] = P.[PersonsID] 			
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	Distinct PCOB.*
FROM	Persons50 AS P
		INNER JOIN PersonCOBCoverage50 AS PCOB
			ON 	PCOB.[mapJobsID]	=	P.[mapJobsID]
			AND	PCOB.[CampusPersonsID]	=	P.[CampusPersonsID]
			-- AND		((ChangeFlag IS NULL) OR (ChangeFlag NOT IN ('I', 'U', 'P')))
			AND	(
					PCOB.[ChangeFlag] IS NULL OR 
					PCOB.[ChangeFlag] = 'S'
				)
			--		PersonsID will be updated when Persons record inserted onto Campus DB
			--		We should not have any record that PersonsID is NULL
			AND		PCOB.[CampusPersonsID] IS NOT NULL
WHERE	P.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(P.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		PCOB.[PersonsID]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

