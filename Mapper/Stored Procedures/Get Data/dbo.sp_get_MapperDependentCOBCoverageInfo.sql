SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperDependentCOBCoverageInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperDependentCOBCoverageInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperDependentCOBCoverageInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperDependentCOBCoverageInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper DependentCOBCoverage50 table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		03/20/2003
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	DCOB.*
FROM	Persons50 AS P
		INNER JOIN Dependents50 AS D
			ON	D.[mapJobsID]		=	P.[mapJobsID]
			AND	D.[PersonsID]		=	P.[PersonsID]
			AND	UPPER(ISNULL(D.[ChangeFlag], '')) 	!= 	'E'
		INNER JOIN DependentCOBCoverage50 AS DCOB
			ON	DCOB.[mapJobsID]	=	P.[mapJobsID]
			AND	DCOB.[PersonsID]	=	P.[PersonsID]
			AND	DCOB.[DependentsID]	=	D.[DependentsID]
			-- AND		((ChangeFlag IS NULL) OR (ChangeFlag NOT IN ('I', 'U', 'P')))
			AND	(
					DCOB.[ChangeFlag] IS NULL OR 
					DCOB.[ChangeFlag] = 'S'
				)
			--		CampusDependentsID will be updated when Dependent record inserted onto Campus DB
			--		We should not have any record that CampusDependentsID is NULL
			AND		DCOB.[CampusPersonsID] 		IS NOT NULL
			AND		DCOB.[CampusDependentsID] 	IS NOT NULL
WHERE	P.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(P.[ChangeFlag], '')) 	!= 	'E'

ORDER BY	
		DCOB.[PersonsID],
		DCOB.[DependentsID],
		DCOB.[PersonCOBCoverageID]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

