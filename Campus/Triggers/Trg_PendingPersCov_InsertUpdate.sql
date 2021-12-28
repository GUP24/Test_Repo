if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_PendingPersCov_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_PendingPersCov_InsertUpdate]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/*********************************************************************************************************************************************************
Modification History
Date		By		Description
________________________________________________________________________________________________________
07/08/2002	Subhash		Modified for the Campus45 changes (to HasCOB, PayPeriodCostPre, PayPeriodCostPost, 
				MonthlyCostPre, MonthlyCostPost and COBRA Fields)
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
7/20/2004	sdarisipudi	Beneficiary Coverage Percents cleanup check included when rejecting a coverage		
10/3/2005	Carlis		TD #4807 - Pending payment records not moving correctly.
10/27/2005	yogesh		updated the ApprovedBy to include -8 for EOI Importing case -- TD 4869
6/1/2006	subhash		Where clause is added for Saveorder values #5396
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
03/15/2010	Subhash		Rejected Pending Coverage table and changes included QC#10353
______________________________________________________________________________________________________
************************************************************************************************************************************************************/

CREATE TRIGGER trg_PendingPersCov_InsertUpdate ON dbo.PendingPersCoverage 
FOR INSERT, UPDATE 
AS

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare	@CBD smalldatetime, @CCD smalldatetime, @CED smalldatetime, @AppFlag int, @APRID int, @PersonsID int, @PCID int, @ADRID int, 
	@PPRID int, @ProcessFlag int, @AddNewFlag int, @MaxAppID int, @AppCCD smalldatetime, @MaxSaveOrder int,
	@MaxRejectedID int, @PFlag int, @AppPersonRecordID int, @ProdID int, @EmployersID int, @ApprovedBy varchar(50),
	@ApprovalDate smalldatetime,@AuditLogonID int,@OldAppFlag tinyint, @OptionsID int, @Volume decimal(18,2),
	@RejectionReason varchar(255)

Declare @ApprovalFlagID_APC int

SET NOCOUNT ON

Select 	@CBD=CoverageBeginDate, @CCD=CoverageChangeDate, @AppFlag=eeApprovalFlagID, @PersonsID=PersonsID, @PCID=PersonsCoverageID, @EmployersID = EmployersID, 
	@APRID=AppPersonRecordID, @PPRID=PendingPersRecordID, @ProcessFlag=ProcessFlag, @CED=CoverageEndDate, @Pflag = ProcessFlag, @ProdID = ProductsID,
	@ApprovedBy=ApprovedBy, @ApprovalDate=ApprovalDate, @AuditLogonID = AuditLogonID, @OptionsID = OptionsID, @Volume = Volume,
	@RejectionReason = RejectionReason
From inserted

Select @OldAppFlag  = eeApprovalFlagID from Deleted

If @OldAppFlag <> @AppFlag
	Begin
		--Select @PFlag from inserted
		if @PFlag = 0 --process flag
		begin
			if ((Select eeApprovalFlagID from AppPersonCoverage where AppPersonRecordID = @APRID) = 1)
				begin
						update PendingPersCoverage set ProcessFlag = 1 where PendingPersRecordID = @PPRID
				end
			else if ((Select count(*) from AppPersonCoverage where AppPersonRecordID = @APRID) = 0)
				begin
						update PendingPersCoverage set ProcessFlag = 1 where PendingPersRecordID = @PPRID
				end
		end
		if (@CED is not null) and (@CED < @CCD)
			Set @CED = @CCD

		if @OldAppFlag = 3 AND @AppFlag = 1
			SET @AppFlag = 3
		-- The ApprovedBy is changed to include -8 as EOI Import processing using -8 to approve EOI records.
		if @AppFlag = 1 OR (@AppFlag = 3 AND (@ApprovedBy > 0 OR @ApprovedBy = -8) AND @ApprovalDate IS NOT NULL)
		Begin

			Select top 1 @AppPersonRecordID = AppPersonRecordID,@ApprovalFlagID_APC = eeApprovalFlagID from AppPersonCoverage Where PersonsCoverageID = @PCID and
				DateDiff(day, CoverageChangeDate, @CCD) = 0  and eeApprovalFlagID In (1,2,3) order by SaveOrder Desc
				
			if (@AppPersonRecordID is null) or (@AppPersonRecordID < 1)
				Set @AddNewFlag = 1
			Else
				Set @AddNewFlag = 0
			If @AddNewFlag = 1 
			Begin
				Select @MaxSaveOrder = isnull(max(SaveOrder),0) +1 from AppPersonCoverage Where PersonsCoverageID = @PCID

				Exec stp_S_NewID 3,1,0,0,0,0,0,@AuditLogonID,@MaxAppID output
				
				-- This code is put in to handle a case wher the EOI gets approved prior to the QLE and the CoverageChangeDate 
				-- between the Pending EOI and QLE records are different
				
				If Exists (Select * from AppPersonCoverage Where PersonsCoverageID = @PCID and eeApprovalFlagID In (1,2,3) AND
								CoverageEndDate is NULL and AppPersonRecordID = @APRID and DateDiff(day, CoverageChangeDate, @CCD) <> 0)
				Begin
					Insert into AppPersonCoverage 	
					(AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate,
					ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID,   EventDate, 
					PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, GoalAmount, PayPeriodCostPre, PayPeriodCostPost, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, 
					Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, PendingFlag, 
					SaveOrder, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,FlexCreditRecordID,ExcessCreditRecordID,Credits,OriginalVolume,VolumeAge )
					Select @MaxAppID,ppc.PersonsCoverageID,ppc.PersonsID,ppc.ProductsID,ppc.OptionsID,ppc.EmployersID,ppc.eeCoverageLevelsID,ppc.CoverageBeginDate,ppc.CoverageChangeDate,@CED,ppc.TerminationAssignmentDate,
							ppc.ProductStartDate,ppc.CarrierStartDate,ppc.CarrierTerminationDate,ppc.ProdOptCovTerminationDate,ppc.CoverageCostChangeDate,ppc.PseudoSSN,ppc.eeElectionTypeID,ppc.eeEventID,ppc.EventDate, 
							ppc.PCPName1,ppc.PCPName2,ppc.EstPCP1Patient,ppc.EstPCP2Patient,ppc.AssignmentDate,ppc.GoalAmount,ppc.PayPeriodCostPre,ppc.PayPeriodCostPost,ppc.MonthlyCostPre,ppc.MonthlyCostPost,ppc.MonthlyPremium, 
							ppc.Volume,ppc.EmployerKey,CASE WHEN @OldAppFlag = 3 THEN 3 ELSE apc.eeApprovalFlagID END, apc.ApprovedBy,apc.ApprovalDate,apc.RejectionReason,apc.ProofDocument,apc.ProofSubmissionDate,apc.ProofRequiredDate,ppc.Rate,ppc.RatePer,0, 
							@MaxSaveOrder,ppc.TaxFlag,ppc.BillingCode,ppc.ReasonID,ppc.ReasonText,ppc.PriorCoverageMonth,ppc.DataChangeDate,ppc.AuditLogonID,null,null,null,ppc.OriginalVolume,ppc.VolumeAge
					from PendingPersCoverage ppc
							INNER JOIN AppPersonCoverage apc ON ppc.AppPersonRecordID = apc.AppPersonRecordID
					Where ppc.PendingPersRecordID = @PPRID

					
					
					If Exists (Select * from AppPersonsLevelCoverage Where AppPersonCoverageID = @APRID)
						Delete from AppPersonsLevelCoverage Where AppPersonCoverageID = @APRID
					
					Delete from AppPersonCoverage Where AppPersonRecordID = @APRID
				End
				Else
					insert 	into AppPersonCoverage 
					(AppPersonRecordID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate,
					ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID,   EventDate, 
					PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, GoalAmount, PayPeriodCostPre, PayPeriodCostPost, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, 
					Volume, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, PendingFlag, 
					SaveOrder, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,FlexCreditRecordID,ExcessCreditRecordID,Credits,OriginalVolume,VolumeAge )
						Select	@MaxAppID, PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, @CED, TerminationAssignmentDate,
							ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID,   EventDate, 
							PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate, GoalAmount, PayPeriodCostPre, PayPeriodCostPost, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, 
							Volume, EmployerKey, @AppFlag, ApprovedBy, ApprovalDate, RejectionReason, ProofDocument, ProofSubmissionDate, ProofRequiredDate, Rate, RatePer, 0, 
							@MaxSaveOrder, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,null,null,null,OriginalVolume,VolumeAge
						From	PendingPersCoverage where PendingPersRecordID = @PPRID

				if (@APRID > 0) or (@APRID is not null)
					update AppPersonCoverage set PendingFlag = 0 where AppPersonRecordID = @APRID
			End
			else If @AddNewFlag = 0
			Begin
				--Select PendingPersRecordID,  eeEventID  from PendingPersCoverage P where P.PendingPersRecordID = @PPRID
				--select 'appflag:', @AppFlag, ' CCD:', @CCD, ' CED"', @CED, ' AppRID:', @AppPersonRecordID, ' PPID:', @PPRID, ' -- update fired on APPC table'

				Update AppPersonCoverage Set OptionsID = P.OptionsID, eeCoverageLevelsID = P.eeCoverageLevelsID, CoverageBeginDate = P.CoverageBeginDate , CoverageChangeDate = P.CoverageChangeDate , 
					CoverageEndDate = @CED, TerminationAssignmentDate = P.TerminationAssignmentDate, ProductStartDate = P.ProductStartDate, CarrierStartDate = P.CarrierStartdate, CarrierTerminationDate = P.CarrierTerminationDate, 
					EmployersID = P.EmployersID, ProdOptCovTerminationdate = P.ProdOptCovTerminationdate, CoverageCostChangeDate = P.CoverageCostChangeDate, PseudoSSN = P.PseudoSSN, eeElectionTypeID = P.eeElectionTypeID, 
					eeEventID = P.eeEventID, EventDate = P.EventDate, PCPName1 = P.PCPName1, PCPName2 = P.PCPName2, GoalAmount = P.GoalAmount , PayPeriodCostPre = P.PayPeriodCostPre, 
					PayPeriodCostPost = P.PayPeriodCostPost, MonthlyCostPre = P.MonthlyCostPre, MonthlyCostPost = P.MonthlyCostPost,  MonthlyPremium = P.MonthlyPremium , Volume = P.Volume , 
					EmployerKey = P.EmployerKey, 
					eeApprovalFlagID = Case When @ApprovalFlagID_APC = 2 then 2 Else @AppFlag End, 
					ApprovedBY = Case When @ApprovalFlagID_APC = 2 then AppPersonCoverage.ApprovedBY Else P.ApprovedBY End, 
					ApprovalDate = Case When @ApprovalFlagID_APC = 2 then AppPersonCoverage.ApprovalDate Else P.ApprovalDate End, 
					RejectionReason = Case When @ApprovalFlagID_APC = 2 then AppPersonCoverage.RejectionReason Else P.RejectionReason End, 
					ProofDocument = Case When @ApprovalFlagID_APC = 2 then AppPersonCoverage.ProofDocument Else P.ProofDocument End, 
					ProofSubmissionDate = Case When @ApprovalFlagID_APC = 2 then AppPersonCoverage.ProofSubmissionDate Else P.ProofSubmissionDate End, 
					ProofRequiredDate = Case When @ApprovalFlagID_APC = 2 then AppPersonCoverage.ProofRequiredDate Else P.ProofRequiredDate End, 
					Rate = P.Rate, PendingFlag = 0, TaxFlag = p.TaxFlag , 
					AuditLogonID= P.AuditLogonID, OriginalVolume = P.OriginalVolume,VolumeAge = P.VolumeAge
					from PendingPersCoverage P where P.PendingPersRecordID = @PPRID and AppPersonCoverage.AppPersonRecordID =   @AppPersonRecordID 
			End

			If (select CheckRejectedEOIFlag from Products Where ProductsID = @ProdID) = 1 -- delete any EOI rejection tracking record
				Exec stp_P_RejectedPendingCoverage @PCID, @PersonsID, @ProdID, @OptionsID, @EmployersID, @Volume, 1, @RejectionReason, 0, @AuditLogonID

			 delete from PendingPersCoverage where PendingPersRecordID = @PPRID
		End
		Else if @AppFlag = 2
			Begin
				if (@CED is not null) and (@CED < @CCD) 
				begin
					Update PendingPersCoverage set CoverageEndDate = @CCD where PendingPersRecordID = @PPRID
				end
			end
		Else if @AppFlag = 4
			Begin
				--Select @MaxRejectedID = isnull(max(RejectedID),0) +1 from RejectedPendingPersCoverage
				Exec stp_S_NewID 15,1,0,0,0,0,0,@AuditLogonID,@MaxRejectedID output

				insert into RejectedPendingPersCoverage 
				(PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
						 AuditLogonID,OriginalVolume,RejectedID,VolumeAge)
				select 	PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
						 AuditLogonID,OriginalVolume,@MaxRejectedID,VolumeAge from PendingPersCoverage where PendingPersRecordID = @PPRID

				If (select CheckRejectedEOIFlag from Products Where ProductsID = @ProdID) = 1
					Begin
						Exec stp_P_RejectedPendingCoverage @PCID, @PersonsID, @ProdID, @OptionsID, @EmployersID, @Volume, 1, @RejectionReason, @MaxRejectedID, @AuditLogonID
					End

				If Exists (Select * from PendingPersLevelCoverage Where PendingPersRecordID = @PPRID)
					Begin
					INSERT INTO RejectedPersonsLevelCoverage (PersonsLevelCoverageID, PersonsCoverageID, CoverageRecordID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, RejectedTableID, CYNYFlag, EmployerKey, AuditLogonID)
						SELECT PendingPersLevelCoverageID, PersonsCoverageID, PendingPersRecordID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, LevelAmount, 1, 0, EmployerKey, AuditLogonID FROM PendingPersLevelCoverage WHERE PendingPersRecordID = @PPRID

					DELETE FROM PendingPersLevelCoverage WHERE PendingPersRecordID = @PPRID
					End
				delete from PendingPersCoverage where PendingPersRecordID = @PPRID

				if( (@APRID > 0) or @APRID is not null) and ((Select count(*) from AppPersonCoverage Where AppPersonRecordID = @APRID) > 0)
					update AppPersonCoverage set PendingFlag = 0 where AppPersonRecordID = @APRID

				-- Delete BeneficiaryCoveragePercents if no other coverages are associated
				If (select BeneficiaryFlag from products where productsid = @ProdID) = 1
					exec Stp_BeneficiaryCoveragePercents_Cleanup @PersonsID,  @ProdID, @EmployersID

			End

		-- For Prod Type : 11 update for PendingPersLevelCoverage Table
		If Exists(Select * from Products Where ProductsID = @ProdID And eeProductTypeID = 11)
			Begin
			If @AddNewFlag = 1
				Begin
				Update PendingPersLevelCoverage Set PendingPersRecordID = @MaxAppID Where PendingPersRecordID = @PPRID
				End
			Else If @AddNewFlag = 0
				Begin
				Update PendingPersLevelCoverage Set PendingPersRecordID = @AppPersonRecordID Where PendingPersRecordID = @PPRID
				End
			End
	End
END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

