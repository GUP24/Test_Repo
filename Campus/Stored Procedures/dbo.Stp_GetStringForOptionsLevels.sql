if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_GetStringForOptionsLevels]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_GetStringForOptionsLevels]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Generating the string based on selected coverage
CAMPUS VERSION: 5.0
DATE CREATED:	02/14/2003
AUTHOR: 	Pradeep Kumar

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
3/8/2004	Subhash		TableFlag parameter included for Multi-level EOI

********************************************************************************/

CREATE PROCEDURE dbo.Stp_GetStringForOptionsLevels
(
@PersonsID Int,
@EmployersID Int,
@AppPCID int,
@PCID int,
@CYNYFlag int, -- 0 - CY , 1 -- NY
@TableFlag int,
@LevelString varchar(50) output
)

AS

Declare @iCount Int, @OptionsLevelsID INT

if @CYNYFlag = 0
	Begin
	if ((@AppPCID < 1 and @PCID > 0) and @TableFlag = 1)
		Begin
		Set @LevelString = ''
		Set @ICount = 0
		Declare curPC cursor for 
			SELECT OptionsLevelsID FROM PersonsLevelCoverage WHERE (PersonsCoverageID = @PCID) AND (PersonsID = @PersonsID) 
			AND (EmployersID = @EmployersID) ORDER BY LevelFlag
		Open curPC
		Fetch next from curPC into @OptionsLevelsID
		while @@Fetch_Status = 0
			Begin
			If @iCount = 0
				Set @LevelString = cast(@OptionsLevelsID as varchar(10))
			Else if @iCount > 0
				Set @LevelString = @LevelString + ':' + cast(@OptionsLevelsID as varchar(10))
			Set @iCount = @iCount + 1
			Fetch next from curPC into @OptionsLevelsID
			End	
		Close curPC
		Deallocate curPC
		Set @iCount = 0
		End
	else if ((@AppPCID > 0 and @PCID > 0) and @TableFlag = 2)
		Begin
		Set @LevelString = ''
		Set @ICount = 0
		Declare curPC cursor for 
			SELECT OptionsLevelsID FROM AppPersonsLevelCoverage WHERE (PersonsCoverageID = @PCID) AND (PersonsID = @PersonsID) 
			AND (EmployersID = @EmployersID) AND (AppPersonCoverageID = @AppPCID) ORDER BY LevelFlag
		Open curPC
		Fetch next from curPC into @OptionsLevelsID
		while @@Fetch_Status = 0
			Begin
			If @iCount = 0
				Set @LevelString = cast(@OptionsLevelsID as varchar(10))
			Else if @iCount > 0
				Set @LevelString = @LevelString + ':' + cast(@OptionsLevelsID as varchar(10))
			Set @iCount = @iCount + 1
			Fetch next from curPC into @OptionsLevelsID
			End	
		Close curPC
		Deallocate curPC
		Set @iCount = 0
		End
	else if ((@AppPCID > 0 and @PCID > 0) and @TableFlag = 3)
		Begin
		Set @LevelString = ''
		Set @ICount = 0
		Declare curPC cursor for 
			SELECT OptionsLevelsID FROM PendingPersLevelCoverage WHERE (PersonsCoverageID = @PCID) AND (PersonsID = @PersonsID) 
			AND (EmployersID = @EmployersID) AND (PendingPersRecordID = @AppPCID) ORDER BY LevelFlag
		Open curPC
		Fetch next from curPC into @OptionsLevelsID
		while @@Fetch_Status = 0
			Begin
			If @iCount = 0
				Set @LevelString = cast(@OptionsLevelsID as varchar(10))
			Else if @iCount > 0
				Set @LevelString = @LevelString + ':' + cast(@OptionsLevelsID as varchar(10))
			Set @iCount = @iCount + 1
			Fetch next from curPC into @OptionsLevelsID
			End	
		Close curPC
		Deallocate curPC
		Set @iCount = 0
		End

	End
Else if @CYNYFlag = 1
	Begin
	If (@TableFlag = 1)
		Begin
		Set @LevelString = ''
		Set @ICount = 0
		Declare curPC cursor for 
			SELECT OptionsLevelsID FROM NextYearPersonsLevelCoverage WHERE (PersonsCoverageID = @PCID) AND (PersonsID = @PersonsID) 
			AND (EmployersID = @EmployersID) ORDER BY LevelFlag
		Open curPC
		Fetch next from curPC into @OptionsLevelsID
		while @@Fetch_Status = 0
			Begin
			If @iCount = 0
				Set @LevelString = cast(@OptionsLevelsID as varchar(10))
			Else if @iCount > 0
				Set @LevelString = @LevelString + ':' + cast(@OptionsLevelsID as varchar(10))
			Set @iCount = @iCount + 1
			Fetch next from curPC into @OptionsLevelsID
			End	
		Close curPC
		Deallocate curPC
		Set @iCount = 0
		End
	else 
		Begin
		Set @LevelString = ''
		Set @ICount = 0
		Declare curPC cursor for 
			SELECT OptionsLevelsID FROM NextYearPendingPersLevelCoverage WHERE (PersonsCoverageID = @PCID) AND (PersonsID = @PersonsID) 
			AND (EmployersID = @EmployersID) ORDER BY LevelFlag
		Open curPC
		Fetch next from curPC into @OptionsLevelsID
		while @@Fetch_Status = 0
			Begin
			If @iCount = 0
				Set @LevelString = cast(@OptionsLevelsID as varchar(10))
			Else if @iCount > 0
				Set @LevelString = @LevelString + ':' + cast(@OptionsLevelsID as varchar(10))
			Set @iCount = @iCount + 1
			Fetch next from curPC into @OptionsLevelsID
			End	
		Close curPC
		Deallocate curPC
		Set @iCount = 0
		End
	End

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GRANT  EXECUTE  ON [dbo].[Stp_GetStringForOptionsLevels]  TO [eeCampus]
GO
