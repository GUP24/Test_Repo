SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetCurrentYearSelectedDisplayLevelBenefit]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetCurrentYearSelectedDisplayLevelBenefit]
GO

CREATE PROCEDURE dbo.Stp_GetCurrentYearSelectedDisplayLevelBenefit 
 @vPersonsCoverageID int,
 @vRecordID int,
 @vTableFlag int,
 @vPersonsID int
AS

set nocount on

If @vTableFlag = 1
	select * from personslevelcoverage where PersonsCoverageID = @vPersonsCoverageID
Else if @vTableFlag = 2
	Select * from AppPersonsLevelCoverage Where PersonsCoverageID = @vPersonsCoverageID And AppPersonCoverageID = @vRecordID
Else if @vTableFlag = 3
	Select * from PendingPersLevelCoverage Where PersonsCoverageID = @vPersonsCoverageID And PendingPersRecordID = @vRecordID


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Stp_GetCurrentYearSelectedDisplayLevelBenefit]  TO [eeCampus]
GO
