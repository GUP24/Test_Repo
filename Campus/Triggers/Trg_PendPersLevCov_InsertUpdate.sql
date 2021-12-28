if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_PendPersLevCov_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_PendPersLevCov_InsertUpdate]
GO


SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO


CREATE TRIGGER Trg_PendPersLevCov_InsertUpdate ON [dbo].[PendingPersLevelCoverage]
FOR INSERT, UPDATE
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

Declare @PersonsCoverageID      	Int,
	@PendingPersRecordID		Int,
	@EmployersID	   		Int,
	@PersonsID	   		Int,
	@OptionsLevelsID   		Int,
	@LevelFlag	   		Int,
	@LevelAmount	   		Int,
	@EmployerKey	   		Int,
	@AuditLogonID	   		Int,
	@PendingPersLevelCoverageID	Int,
	@MaxCount 			Int,
	@RecordID			Int

Declare OptLevelEOI cursor FAST_FORWARD for
	Select I.PendingPersLevelCoverageID, I.PersonsCoverageID, I.PendingPersRecordID, I.EmployersID, I.PersonsID,
	I.OptionsLevelsID, I.LevelFlag, I.LevelAmount, I.EmployerKey, I.AuditLogonID From Inserted I
Open  OptLevelEOI
Fetch Next from OptLevelEOI into @PendingPersLevelCoverageID , @PersonsCoverageID , @RecordID , @EmployersID , @PersonsID ,
	@OptionsLevelsID , @LevelFlag , @LevelAmount , @EmployerKey , @AuditLogonID 

While @@Fetch_Status = 0
	begin
	If Not Exists (Select * from PendingPersCoverage PPC, Inserted I Where PPC.PendingPersRecordID = I.PendingPersRecordID And PPC.PersonsCoverageID = I.PersonsCoverageID)
		Begin -- EOI Approval, move record to App Level table
		Select @MaxCount = count(*) from AppPersonsLevelCoverage where PersonsCoverageID = @PersonsCoverageID and
			EmployersID = @EmployersID and PersonsID = @PersonsID and LevelFlag = @LevelFlag and AppPersonCoverageID = @RecordID
		if @MaxCount > 0 
			Begin
			Update AppPersonsLevelCoverage 
				Set OptionsLevelsID = @OptionsLevelsID,
	       			LevelAmount = @LevelAmount, 
				EmployerKey = @EmployerKey, 
				AuditLogonID = @AuditLogonID
				Where PersonsCoverageID = @PersonsCoverageID 
				and EmployersID = @EmployersID and 
	       			PersonsID = @PersonsID and LevelFlag  = @LevelFlag
				and AppPersonCoverageID = @RecordID
			End
		else
			Begin
			Insert into AppPersonsLevelCoverage (PersonsCoverageID, AppPersonCoverageID, EmployersID, PersonsID, OptionsLevelsID,
	    			LevelFlag, LevelAmount, EmployerKey, AuditLogonID)
		    		Values (@PersonsCoverageID, @RecordID, @EmployersID, @PersonsID, @OptionsLevelsID, @LevelFlag,
				@LevelAmount, @EmployerKey, @AuditLogonID)
			End
		Delete From PendingPersLevelCoverage Where PendingPersLevelCoverageID = @PendingPersLevelCoverageID
		End
	Fetch Next from OptLevelEOI into @PendingPersLevelCoverageID , @PersonsCoverageID , @RecordID , @EmployersID , @PersonsID ,
	@OptionsLevelsID , @LevelFlag , @LevelAmount , @EmployerKey , @AuditLogonID 
	End
Close OptLevelEOI
Deallocate OptLevelEOI

END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


