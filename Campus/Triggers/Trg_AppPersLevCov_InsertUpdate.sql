if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_AppPersLevCov_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_AppPersLevCov_InsertUpdate]
GO

SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_AppPersLevCov_InsertUpdate ON [dbo].[AppPersonsLevelCoverage]
FOR INSERT, UPDATE
AS


/* -------------------------------------------------------------------------------------
   Created 12/16/02
-------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

Declare @PersonsCoverageID      	Int,
	@AppPersonCoverageID	Int,
	@EmployersID	   		Int,
	@PersonsID	   		Int,
	@OptionsLevelsID   		Int,
	@LevelFlag	   		Int,
	@LevelAmount	   		Int,
	@EmployerKey	   		Int,
	@AuditLogonID	   		Int,
	@PersonsLevelsCoverageID	Int,
	@MaxCount 			Int

Declare OptLevel cursor for
	Select I.PersonsLevelsCoverageID, I.PersonsCoverageID, I.AppPersonCoverageID, I.EmployersID, I.PersonsID,
	I.OptionsLevelsID, I.LevelFlag, I.LevelAmount, I.EmployerKey, I.AuditLogonID From Inserted I
Open  OptLevel
Fetch Next from OptLevel into @PersonsLevelsCoverageID , @PersonsCoverageID , @AppPersonCoverageID , @EmployersID , @PersonsID ,
	@OptionsLevelsID , @LevelFlag , @LevelAmount , @EmployerKey , @AuditLogonID 

While @@Fetch_Status = 0
	begin
	If Not Exists (Select * from AppPersonCoverage APC, Inserted I Where APC.AppPersonRecordID = I.AppPersonCoverageID)
		Begin
		Select @MaxCount = count(*) from PersonsLevelCoverage where PersonsCoverageID = @PersonsCoverageID and
			EmployersID = @EmployersID and PersonsID = @PersonsID and LevelFlag = @LevelFlag
		if @MaxCount > 0 
			Begin
			Update PersonsLevelCoverage 
				Set OptionsLevelsID = @OptionsLevelsID,
	       			LevelAmount = @LevelAmount, 
				EmployerKey = @EmployerKey, 
				AuditLogonID = @AuditLogonID
				Where PersonsCoverageID = @PersonsCoverageID 
				and EmployersID = @EmployersID and 
	       			PersonsID = @PersonsID and LevelFlag  = @LevelFlag
			End
		else
			Begin
			Insert into PersonsLevelCoverage (PersonsCoverageID, EmployersID, PersonsID, OptionsLevelsID,
	    			LevelFlag, LevelAmount, EmployerKey, AuditLogonID)
		    		Values (@PersonsCoverageID, @EmployersID, @PersonsID, @OptionsLevelsID, @LevelFlag,
				@LevelAmount, @EmployerKey, @AuditLogonID)
			End
		Delete From AppPersonsLevelCoverage Where PersonsLevelsCoverageID = @PersonsLevelsCoverageID
		End	
	Fetch Next from OptLevel into @PersonsLevelsCoverageID , @PersonsCoverageID , @AppPersonCoverageID , @EmployersID , @PersonsID ,
	@OptionsLevelsID , @LevelFlag , @LevelAmount , @EmployerKey , @AuditLogonID 
	End
Close Optlevel
Deallocate OptLevel

END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

