SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperNextYearDependentCoveragesInfo_Given_PersonsID    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperNextYearDependentCoveragesInfo_Given_PersonsID]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperNextYearDependentCoveragesInfo_Given_PersonsID]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperNextYearDependentCoveragesInfo_Given_PersonsID]
							@intMapEmpID	int,
							@intMapJobID	int,
							@intPersonsID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper PersonCoverage table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/30/2001
*******************************************************************/

AS

SET NOCOUNT ON

SELECT 	
		[DependentsID] 			= DC.[CampusDependentsID],
		[EmployersID] 			= PC.[EmployersID],
		[ProductsID] 			= PC.[ProductsID],
		[SameOptionFlag] 		= '0',
		[SameCovFlag] 			= '0',
		[PCPName1] 				= PC.[PCPName1],
		[PCPName2] 				= PC.[PCPName1],
		[EventsID] 				= '2',
		[EventDate] 			= GETDATE(),
		[IsCoveredForOE]		= 'True',
		[AuditLogonID] 			= '-99',
		[PersonsID] 			= PC.[CampusPersonsID],
		[OptionsID] 			= PC.[OptionsID],
		[CoverageLevelsID] 		= PC.[eeCoverageLevelsID]

FROM	AppPersonCoverage45 AS PC
		INNER JOIN AppDependentCoverage45 AS DC
			ON DC.[PersonsCoverageID] = PC.[PersonsCoverageID]
WHERE	PC.[mapJobsID] = @intMapJobID
AND		PC.CampusPersonsID = CAST(@intPersonsID AS varchar)
AND		((pc.ChangeFlag IS NULL) OR (pc.ChangeFlag NOT IN ('I', 'U')))


RETURN






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

