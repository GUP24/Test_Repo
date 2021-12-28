SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperNextYearDependentCoveragesInfo_Given_PersonsID_ProductsID    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperNextYearDependentCoveragesInfo_Given_PersonsID_ProductsID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperNextYearDependentCoveragesInfo_Given_PersonsID_ProductsID]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperNextYearDependentCoveragesInfo_Given_PersonsID_ProductsID]
							@intMapEmpID	int,
							@intMapJobID	int,
							@intPersonsID	int,
							@intProductsID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper PersonCoverage table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/30/2001
			Hung Bui	Modified	03/14/2003
									5.0
			Thuy Bui	Modified	12/09/2003
									Do not pull record w/o CampusDependentsID populated
*******************************************************************/

AS

SET NOCOUNT ON

SELECT 	
		[DependentsID] 			= CAST(DC.[CampusDependentsID] AS varchar),
		[EmployersID] 			= CAST(PC.[EmployersID] AS varchar),
		[ProductsID] 			= CAST(PC.[ProductsID] AS varchar),
		[SameOptionFlag] 		= '0',
		[SameCovFlag] 			= '0',
		[PCPName1] 				= PC.[PCPName1],
		[PCPName2] 				= PC.[PCPName1],
		[EventsID] 				= '2',
		[EventDate] 			= CONVERT(varchar, GETDATE(), 101),
		[IsCoveredForOE]		= 
			CASE
				WHEN DC.[CoverageEndDate] IS NULL THEN 'True'
				ELSE 'False'
			END,
		[AuditLogonID] 			= '-99',
		[PersonsID] 			= CAST(PC.[CampusPersonsID] AS varchar),
		[EstPCP1Patient]		= CAST(DC.[EstPCP1Patient] AS varchar),
		[EstPCP2Patient]		= CAST(DC.[EstPCP2Patient] AS varchar)

FROM	AppPersonCoverage50 AS PC
		INNER JOIN AppDependentCoverage50 AS DC
			ON DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
WHERE	PC.[mapJobsID] = @intMapJobID
AND		PC.CampusPersonsID = CAST(@intPersonsID AS varchar)
AND		PC.[ProductsID] = @intProductsID
AND		((pc.ChangeFlag IS NULL) OR (pc.ChangeFlag NOT IN ('I', 'U')))
AND		DC.[CampusDependentsID] IS NOT NULL

ORDER BY
		DC.[CampusDependentsID]
		
		
RETURN






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

