if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NYPendingPersCov_UpdateInsert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NYPendingPersCov_UpdateInsert]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

--OK for coampus 4.0 - PK
CREATE TRIGGER trg_NYPendingPersCov_UpdateInsert ON dbo.NextYearPendingPersCoverage 
FOR INSERT, UPDATE

AS
/*
MODIFICATION HISTORY

11/08/2003  kbeke    	If ApprovalFlag = 1, and NYPC.CCD <> NYPPC.CCD, should still synch if NYPPC.CCD is before/equal to PlanStartDate
10/10/2004	subhash		next year pending record should synch when the appflag = 1 (when record is approved)
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
03/15/2010	Subhash		Rejected Pending Coverage table and changes included QC#10353
*/

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare	@CCD smalldatetime,
    	@AppFlag int,
    	@PerCovID int ,
		@MaxRejectedID int,
		@eeElectionTypeID int,
		@OldAppFlag tinyint

Declare @AuditLogonID int, @PersonsID int, @ProdID int, @OptionsID int, @EmployersID int, @Volume decimal(18,2), @RejectionReason varchar(255) 

SET NOCOUNT ON

select 	@PerCovID = PersonsCoverageID, @CCD = CoverageChangeDate, @AppFlag = eeApprovalFlagID, @eeElectionTypeID = eeElectionTypeID,
		@AuditLogonID = AuditLogonID, @PersonsID = PersonsID, @ProdID = ProductsID, @OptionsID = OptionsID, @EmployersID = EmployersID,
		@Volume = Volume, @RejectionReason = RejectionReason
    	from inserted

Select @OldAppFlag = eeApprovalFlagID from Deleted

/*if (@AppFlag = 1) and ( exists ( select * 
                                 from NextYearPersonCoverage c inner join NextYearProducts r on c.ProductsID = r.ProductsID
                                 where c.PersonsCoverageID = @PerCovID 
                                 and ( dateDiff(day, c.CoverageChangeDate ,@CCD) = 0  
                                     or datediff(day, @CCD, r.ProductPlanStartDate) >= 0 )
                                ) 
                      )
*/
If @OldAppFlag <> @AppFlag
	Begin
		if (@AppFlag = 1)
			begin

				update NextYearPersonCoverage
				set PersonsID = ppc.PersonsID, 
					ProductsID = ppc.ProductsID,
					OptionsID = ppc.OptionsID,
					EmployersID = ppc.EmployersID,
					eeCoverageLevelsID = ppc.eeCoverageLevelsID,
					CoverageBeginDate = ppc.CoverageBeginDate,
					CoverageChangeDate = ppc.CoverageChangeDate,
					CoverageEndDate = ppc.CoverageEndDate,
					TerminationAssignmentDate = Null,
					eeElectionTypeID = ppc.eeElectionTypeID,
					eeEventID = ppc.eeEventID,
					EventDate = ppc.EventDate,
					PCPName1 = ppc.PCPName1, 
					PCPName2 = ppc.PCPName2,
					PayPeriodCostPre = ppc.PayPeriodCostPre,
					PayPeriodCostPost = ppc.PayPeriodCostPost,
					GoalAmount = ppc.GoalAmount,
					MonthlyCostPre = ppc.MonthlyCostPre,
					MonthlyCostPost = ppc.MonthlyCostPost,
					MonthlyPremium = ppc.MonthlyPremium,
					Volume = ppc.Volume,
					EmployerKey = ppc.EmployerKey,
					Rate = ppc.Rate,
					TaxFlag = ppc.TaxFlag,
					AuditLogonID = ppc.AuditLogonID,
					OriginalVolume = ppc.OriginalVolume,
					VolumeAge = ppc.VolumeAge
				from NextYearPendingPersCoverage ppc
				where ppc.PersonsCoverageID = @PerCovID 
				and NextYearPersonCoverage.PersonsCoverageID = ppc.PersonsCoverageID

				If Exists (Select * from NextYearPendingPersLevelCoverage Where PersonsCoverageID = @PerCovID) -- For PType 11
					Begin
					If Exists (Select * From NextYearPersonsLevelCoverage Where PersonsCoverageID = @PerCovID)
						Begin
						Update 	NextYearPersonsLevelCoverage
						Set	OptionsLevelsID = nyplc.OptionsLevelsID,
							LevelAmount = nyplc.LevelAmount,
							EmployerKey = nyplc.EmployerKey,
							AuditLogonID = nyplc.AuditLogonID
						From 	NextYearPendingPersLevelCoverage nyplc
						Where	NextYearPersonsLevelCoverage.PersonsCoverageID = @PerCovID
							And NextYearPersonsLevelCoverage.PersonsCoverageID = nyplc.PersonsCoverageID
							And NextYearPersonsLevelCoverage.LevelFlag = nyplc.LevelFlag
						End
					Else
						Begin
						Insert Into NextYearPersonsLevelCoverage (PersonsCoverageID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, EmployerKey, AuditLogonID )
							Select PersonsCoverageID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, EmployerKey, AuditLogonID 
							From NextYearPendingPersLevelCoverage  Where PersonsCoverageID = @PerCovID
						End
					Delete From NextYearPendingPersLevelCoverage Where PersonsCoverageID = @PerCovID
					End

				If (select CheckRejectedEOIFlag from NextYearProducts Where ProductsID = @ProdID) = 1 -- delete any EOI rejection tracking record
				Begin
					Exec stp_P_RejectedPendingCoverage @PerCovID, @PersonsID, @ProdID, @OptionsID, @EmployersID, @Volume, 2, @RejectionReason, 0, @AuditLogonID
				End

				delete NextYearPendingPersCoverage where PersonsCoverageID = @PerCovID and eeElectionTypeID = @eeElectionTypeID
			end

		if (@AppFlag = 4) 
			begin
				--Select @MaxRejectedID = isnull(max(RejectedID), 0 )  + 1  from RejectedNYPendingPersCoverage

				Exec stp_S_NewID 14,1,0,0,0,0,0,@AuditLogonID,@MaxRejectedID output
				--Select 'RejectedID', @MaxRejectedID
				Insert  into RejectedNYPendingPersCoverage
				(PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,
				ProductStartDate,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,
				PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,
				Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,ProofRequiredDate,Rate,RatePer,TaxFlag,BillingCode,
				ConfirmationFlag,ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,AuditLogonID,RejectedID,OriginalVolume,VolumeAge)
				select PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,
				ProductStartDate,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,
				PCPName1,PCPName2,EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,MonthlyPremium,
				Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,ProofRequiredDate,Rate,RatePer,TaxFlag,BillingCode,
				ConfirmationFlag,ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,AuditLogonID,@MaxRejectedID,OriginalVolume,VolumeAge
				from NextYearPendingPersCoverage where PersonsCoverageID = @PerCovID and eeElectionTypeID = @eeElectionTypeID

				If Exists (Select * from NextYearPendingPersLevelCoverage Where PersonsCoverageID = @PerCovID) -- For PType 11
					Begin
					INSERT INTO RejectedPersonsLevelCoverage (PersonsLevelCoverageID, PersonsCoverageID, CoverageRecordID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, RejectedTableID, CYNYFlag, EmployerKey, AuditLogonID)
						SELECT PendingPersLevelCoverageID, PersonsCoverageID, @MaxRejectedID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, 1, 1, EmployerKey, AuditLogonID FROM NextYearPendingPersLevelCoverage WHERE PersonsCoverageID = @PerCovID

					DELETE FROM NextYearPendingPersLevelCoverage WHERE PersonsCoverageID = @PerCovID
					End

				If (select CheckRejectedEOIFlag from NextYearProducts Where ProductsID = @ProdID) = 1 -- insert/update EOI rejection tracking record
				Begin
					Exec stp_P_RejectedPendingCoverage @PerCovID, @PersonsID, @ProdID, @OptionsID, @EmployersID, @Volume, 2, @RejectionReason, @MaxRejectedID, @AuditLogonID
				End

				delete NextYearPendingPersCoverage where PersonsCoverageID = @PerCovID and eeElectionTypeID = @eeElectionTypeID
			end
	END

END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

