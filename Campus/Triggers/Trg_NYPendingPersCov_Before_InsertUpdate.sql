if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NYPendingPersCov_Before_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NYPendingPersCov_Before_InsertUpdate]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NYPendingPersCov_Before_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NYPendingPersCov_Before_Insert]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_NYPendingPersCov_Before_Insert ON dbo.NextYearPendingPersCoverage 
INSTEAD OF INSERT
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:	TerminationAssignmentDate
CAMPUS VERSION: 5.0 Patch C
DATE CREATED:	[08/20/2003]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
12/4/2003	yogesh			converted date format
___________________________________________________________________________________________________________________
1/30/2004	subhash		#5514 CoverageCostChangeDate is same as CoverageChangeDate or later (can not be before)
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
3/18/2004	yogesh		added FAST_FORWARD to the cursor
5/27/2004	yogesh		added eeelectiontypeid to the cursor and list as it is part of PK
10/10/2004	subhash		eeElectionType joined included in join and where clause changed for ppc record during update
7/25/2005	yogesh		added the FastAppStatusFlag to the update and insert statement
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		separated [trg_NYPendingPersCov_Before_InsertUpdate] into [Trg_NYPendingPersCov_Before_Insert] and [Trg_NYPendingPersCov_Before_Update]
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
--------------------------------------------------------------------------------------------------------------------------------------------*/

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @PPRID int, @CCD smalldatetime, @CED smalldatetime, @TADate smalldatetime, @ADate smalldatetime

		Declare @DBTADate smalldatetime, @DBADate smalldatetime,@eeElectionTypeID int

		Declare @CovCostCngDt smalldatetime

		Declare Csr_PendingPersCov_before_Cursor Cursor FAST_FORWARD for 
			Select PersonsCoverageID ,CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate, AssignmentDate, CoverageCostChangeDate,eeElectionTypeID from Inserted
			
		SET NOCOUNT ON

		Open  Csr_PendingPersCov_before_Cursor
		Fetch Next from Csr_PendingPersCov_before_Cursor into @PPRID,@CCD, @CED,@TADate,@ADate, @CovCostCngDt,@eeElectiontypeID

		While @@Fetch_Status = 0
			BEGIN
				Set @DBTADate = null
				Set @DBADate = null
				if ( (convert(smalldatetime,@CovCostCngDt,101) < convert(smalldatetime,@CCD,101)) OR (@CovCostCngDt IS NULL) )
				begin
					Set @CovCostCngDt = @CCD
				end

				Set @CovCostCngDt = convert(varchar, @CovCostCngDt,101)	
				if (@CED is NOT NULL and @CED < @CCD)
					set @CED = @CCD

				if exists (Select * from NextYearPendingPersCoverage Where PersonsCoverageID  = @PPRID and eeElectionTypeID = @eeElectionTypeID)
					BEGIN
						-- UPDATE
						Select @DBTADate  = TerminationAssignmentDate , @DBADate  = AssignmentDate from NextYearPendingPersCoverage Where PersonsCoverageID  = @PPRID
						
						if @CED is NOT NULL 
							BEGIN
								if @TADate is NULL and @DBTADate is NULL -- Handles Enrollment Modification
									BEGIN
										Set @TADate = convert(smalldatetime,getdate(),101)
										Set @ADate = convert(smalldatetime,@DBADate,101)
									END
							END
						else
							BEGIN
								if @DBTADate is NOT NULL
									BEGIN
										Set @TADate = null
										Set @ADate = convert(smalldatetime,getdate(),101)
									END
							END

						Update ppc
							Set  ppc.PersonsID	 = I.PersonsID,
	 							ppc.ProductsID	 = I.ProductsID,
	 							ppc.OptionsID	 = I.OptionsID,
	 							ppc.EmployersID	 = I.EmployersID,
	 							ppc.eeCoverageLevelsID	 = I.eeCoverageLevelsID,
	 							ppc.CoverageBeginDate	 = I.CoverageBeginDate,
	 							ppc.CoverageChangeDate	 = I.CoverageChangeDate,
	 							ppc.CoverageEndDate	 = @CED,
	 							ppc.TerminationAssignmentDate	 = @TADate,
	 							ppc.ProductStartDate	 = I.ProductStartDate,
	 							ppc.CarrierStartDate	 = I.CarrierStartDate,
	 							ppc.CarrierTerminationDate	 = I.CarrierTerminationDate,
	 							ppc.ProdOptCovTerminationDate	 = I.ProdOptCovTerminationDate,
	 							ppc.CoverageCostChangeDate	 = @CovCostCngDt,
	 							ppc.PseudoSSN	 = I.PseudoSSN,
	 							ppc.eeElectionTypeID	 = I.eeElectionTypeID,
	 							ppc.eeEventID	 = I.eeEventID,
	 							ppc.EventDate	 = I.EventDate,
	 							ppc.PCPName1	 = I.PCPName1,
	 							ppc.PCPName2	 = I.PCPName2,
	 							ppc.EstPCP1Patient	 = I.EstPCP1Patient,
	 							ppc.EstPCP2Patient	 = I.EstPCP2Patient,
	 							ppc.AssignmentDate	 = @ADate,
	 							ppc.GoalAmount	 = I.GoalAmount,
	 							ppc.PayPeriodCostPre	 = I.PayPeriodCostPre,
	 							ppc.PayPeriodCostPost	 = I.PayPeriodCostPost,
	 							ppc.MonthlyCostPre	 = I.MonthlyCostPre,
	 							ppc.MonthlyCostPost	 = I.MonthlyCostPost,
	 							ppc.MonthlyPremium	 = I.MonthlyPremium,
	 							ppc.Volume	 = I.Volume,
	 							ppc.EmployerKey	 = I.EmployerKey,
	 							ppc.eeApprovalFlagID	 = I.eeApprovalFlagID,
	 							ppc.ApprovedBy	 = I.ApprovedBy,
	 							ppc.ApprovalDate	 = I.ApprovalDate,
	 							ppc.RejectionReason	 = I.RejectionReason,
	 							ppc.ProofDocument	 = I.ProofDocument,
	 							ppc.ProofSubmissionDate	 = I.ProofSubmissionDate,
	 							ppc.ProofRequiredDate	 = I.ProofRequiredDate,
	 							ppc.Rate	 = I.Rate,
	 							ppc.RatePer	 = I.RatePer,
	 							ppc.TaxFlag	 = I.TaxFlag,	 					
	 							ppc.BillingCode	 = I.BillingCode,
	 							ppc.ConfirmationFlag = i.ConfirmationFlag,
	 							ppc.ConfirmationDateTime = I.ConfirmationDateTime,
	 							ppc.ReasonID	 = I.ReasonID,
	 							ppc.ReasonText	 = I.ReasonText,
	 							ppc.PriorCoverageMonth	 = I.PriorCoverageMonth,
	 							ppc.DataChangeDate = i.DataChangeDate,
								ppc.AuditLogonID	 = I.AuditLogonID ,
								ppc.OriginalVolume = i.OriginalVolume,
								ppc.VolumeAge = i.VolumeAge,
								ppc.FastAppStatusFlag = i.FastAppStatusFlag
								from NextYearPendingPersCoverage ppc INNER JOIN Inserted I on 
								ppc.PersonsCoverageID  = I.PersonsCoverageID And ppc.eeElectionTypeID = I.eeElectionTypeID
								Where ppc.PersonsCoverageID = @PPRID and ppc.eeElectionTypeID = @eeElectiontypeID
					END
				Else
					BEGIN
						-- INSERT
						if @CED is NOT NULL and @TADate is NULL
							Set @TADate = convert(smalldatetime,getdate(),101)

						if @CED IS NULL and @TADate is NOT NULL
							Set @TADate = null

						if (@CED is NOT NULL and @CED < @CCD)
							set @CED = @CCD

						 INSERT INTO NextYearPendingPersCoverage 
						 (PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
						 AuditLogonID,OriginalVolume,VolumeAge,FastAppStatusFlag)
						 Select PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,@CED,@TADate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,@CovCostCngDt,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
						 AuditLogonID,OriginalVolume,VolumeAge,0 from Inserted where PersonsCoverageID = @PPRID and eeElectionTypeID = @eeElectionTypeID
		 
					END
				Fetch Next from Csr_PendingPersCov_before_Cursor into @PPRID,@CCD, @CED,@TADate,@ADate, @CovCostCngDt,@eeElectionTypeID
			END

		close Csr_PendingPersCov_before_Cursor
		deallocate Csr_PendingPersCov_before_Cursor

	END
ELSE
	-- Trigger Bypass
	BEGIN
		INSERT INTO NextYearPendingPersCoverage 
			(PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
			CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
			ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
			EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
			MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
			ProofRequiredDate,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
			AuditLogonID,OriginalVolume,VolumeAge,FastAppStatusFlag)
		Select PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
			CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
			ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
			EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
			MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
			ProofRequiredDate,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
			AuditLogonID,OriginalVolume,VolumeAge,FastAppStatusFlag
		From Inserted
	END
GO



if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NYPendingPersCov_Before_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NYPendingPersCov_Before_Update]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_NYPendingPersCov_Before_Update ON dbo.NextYearPendingPersCoverage 
INSTEAD OF UPDATE
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:	TerminationAssignmentDate
CAMPUS VERSION: 5.0 Patch C
DATE CREATED:	[08/20/2003]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
12/4/2003	yogesh			converted date format
___________________________________________________________________________________________________________________
1/30/2004	subhash		#5514 CoverageCostChangeDate is same as CoverageChangeDate or later (can not be before)
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
3/18/2004	yogesh		added FAST_FORWARD to the cursor
5/27/2004	yogesh		added eeelectiontypeid to the cursor and list as it is part of PK
10/10/2004	subhash		eeElectionType joined included in join and where clause changed for ppc record during update
7/25/2005	yogesh		added the FastAppStatusFlag to the update and insert statement
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		separated [trg_NYPendingPersCov_Before_InsertUpdate] into [Trg_NYPendingPersCov_Before_Insert] and [Trg_NYPendingPersCov_Before_Update]
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
--------------------------------------------------------------------------------------------------------------------------------------------*/

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @PPRID int, @CCD smalldatetime, @CED smalldatetime, @TADate smalldatetime, @ADate smalldatetime

		Declare @DBTADate smalldatetime, @DBADate smalldatetime,@eeElectionTypeID int

		Declare @CovCostCngDt smalldatetime

		Declare Csr_PendingPersCov_before_Cursor Cursor FAST_FORWARD for 
			Select PersonsCoverageID ,CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate, AssignmentDate, CoverageCostChangeDate,eeElectionTypeID from Inserted
			
		SET NOCOUNT ON

		Open  Csr_PendingPersCov_before_Cursor
		Fetch Next from Csr_PendingPersCov_before_Cursor into @PPRID,@CCD, @CED,@TADate,@ADate, @CovCostCngDt,@eeElectiontypeID

		While @@Fetch_Status = 0
			BEGIN
				Set @DBTADate = null
				Set @DBADate = null
				if ( (convert(smalldatetime,@CovCostCngDt,101) < convert(smalldatetime,@CCD,101)) OR (@CovCostCngDt IS NULL) )
				begin
					Set @CovCostCngDt = @CCD
				end

				Set @CovCostCngDt = convert(varchar, @CovCostCngDt,101)	

				if (@CED is NOT NULL and @CED < @CCD)
					set @CED = @CCD		

				if exists (Select * from NextYearPendingPersCoverage Where PersonsCoverageID  = @PPRID and eeElectionTypeID = @eeElectionTypeID)
					BEGIN
						-- UPDATE
						Select @DBTADate  = TerminationAssignmentDate , @DBADate  = AssignmentDate from NextYearPendingPersCoverage Where PersonsCoverageID  = @PPRID
						
						if @CED is NOT NULL 
							BEGIN
								if @TADate is NULL and @DBTADate is NULL -- Handles Enrollment Modification
									BEGIN
										Set @TADate = convert(smalldatetime,getdate(),101)
										Set @ADate = convert(smalldatetime,@DBADate,101)
									END
							END
						else
							BEGIN
								if @DBTADate is NOT NULL
									BEGIN
										Set @TADate = null
										Set @ADate = convert(smalldatetime,getdate(),101)
									END
							END

						Update ppc
							Set  ppc.PersonsID	 = I.PersonsID,
	 							ppc.ProductsID	 = I.ProductsID,
	 							ppc.OptionsID	 = I.OptionsID,
	 							ppc.EmployersID	 = I.EmployersID,
	 							ppc.eeCoverageLevelsID	 = I.eeCoverageLevelsID,
	 							ppc.CoverageBeginDate	 = I.CoverageBeginDate,
	 							ppc.CoverageChangeDate	 = I.CoverageChangeDate,
	 							ppc.CoverageEndDate	 = @CED,
	 							ppc.TerminationAssignmentDate	 = @TADate,
	 							ppc.ProductStartDate	 = I.ProductStartDate,
	 							ppc.CarrierStartDate	 = I.CarrierStartDate,
	 							ppc.CarrierTerminationDate	 = I.CarrierTerminationDate,
	 							ppc.ProdOptCovTerminationDate	 = I.ProdOptCovTerminationDate,
	 							ppc.CoverageCostChangeDate	 = @CovCostCngDt,
	 							ppc.PseudoSSN	 = I.PseudoSSN,
	 							ppc.eeElectionTypeID	 = I.eeElectionTypeID,
	 							ppc.eeEventID	 = I.eeEventID,
	 							ppc.EventDate	 = I.EventDate,
	 							ppc.PCPName1	 = I.PCPName1,
	 							ppc.PCPName2	 = I.PCPName2,
	 							ppc.EstPCP1Patient	 = I.EstPCP1Patient,
	 							ppc.EstPCP2Patient	 = I.EstPCP2Patient,
	 							ppc.AssignmentDate	 = @ADate,
	 							ppc.GoalAmount	 = I.GoalAmount,
	 							ppc.PayPeriodCostPre	 = I.PayPeriodCostPre,
	 							ppc.PayPeriodCostPost	 = I.PayPeriodCostPost,
	 							ppc.MonthlyCostPre	 = I.MonthlyCostPre,
	 							ppc.MonthlyCostPost	 = I.MonthlyCostPost,
	 							ppc.MonthlyPremium	 = I.MonthlyPremium,
	 							ppc.Volume	 = I.Volume,
	 							ppc.EmployerKey	 = I.EmployerKey,
	 							ppc.eeApprovalFlagID	 = I.eeApprovalFlagID,
	 							ppc.ApprovedBy	 = I.ApprovedBy,
	 							ppc.ApprovalDate	 = I.ApprovalDate,
	 							ppc.RejectionReason	 = I.RejectionReason,
	 							ppc.ProofDocument	 = I.ProofDocument,
	 							ppc.ProofSubmissionDate	 = I.ProofSubmissionDate,
	 							ppc.ProofRequiredDate	 = I.ProofRequiredDate,
	 							ppc.Rate	 = I.Rate,
	 							ppc.RatePer	 = I.RatePer,
	 							ppc.TaxFlag	 = I.TaxFlag,	 					
	 							ppc.BillingCode	 = I.BillingCode,
	 							ppc.ConfirmationFlag = i.ConfirmationFlag,
	 							ppc.ConfirmationDateTime = I.ConfirmationDateTime,
	 							ppc.ReasonID	 = I.ReasonID,
	 							ppc.ReasonText	 = I.ReasonText,
	 							ppc.PriorCoverageMonth	 = I.PriorCoverageMonth,
	 							ppc.DataChangeDate = i.DataChangeDate,
								ppc.AuditLogonID	 = I.AuditLogonID ,
								ppc.OriginalVolume = i.OriginalVolume,
								ppc.VolumeAge = i.VolumeAge,
								ppc.FastAppStatusFlag = i.FastAppStatusFlag
								from NextYearPendingPersCoverage ppc INNER JOIN Inserted I on 
								ppc.PersonsCoverageID  = I.PersonsCoverageID And ppc.eeElectionTypeID = I.eeElectionTypeID
								Where ppc.PersonsCoverageID = @PPRID and ppc.eeElectionTypeID = @eeElectiontypeID
					END
				Else
					BEGIN
						-- INSERT
						if @CED is NOT NULL and @TADate is NULL
							Set @TADate = convert(smalldatetime,getdate(),101)

						if @CED IS NULL and @TADate is NOT NULL
							Set @TADate = null

						if (@CED is NOT NULL and @CED < @CCD)
							set @CED = @CCD

						 INSERT INTO NextYearPendingPersCoverage 
						 (PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
						 AuditLogonID,OriginalVolume,VolumeAge,FastAppStatusFlag)
						 Select PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,@CED,@TADate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,@CovCostCngDt,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,TaxFlag,BillingCode,ConfirmationFlag,ConfirmationDateTime,ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,
						 AuditLogonID,OriginalVolume,VolumeAge,0 from Inserted where PersonsCoverageID = @PPRID and eeElectionTypeID = @eeElectionTypeID
		 
					END
				Fetch Next from Csr_PendingPersCov_before_Cursor into @PPRID,@CCD, @CED,@TADate,@ADate, @CovCostCngDt,@eeElectionTypeID
			END

		close Csr_PendingPersCov_before_Cursor
		deallocate Csr_PendingPersCov_before_Cursor

	END
ELSE
	-- Trigger Bypass
	BEGIN
		Update nyppc
		Set PersonsID					= I.PersonsID,
			ProductsID					= I.ProductsID,
			OptionsID					= I.OptionsID,
			EmployersID					= I.EmployersID,
			eeCoverageLevelsID			= I.eeCoverageLevelsID,
			CoverageBeginDate			= I.CoverageBeginDate,
			CoverageChangeDate			= I.CoverageChangeDate,
			CoverageEndDate				= I.CoverageEndDate,
			TerminationAssignmentDate	= I.TerminationAssignmentDate,
			ProductStartDate			= I.ProductStartDate,
			CarrierStartDate			= I.CarrierStartDate,
			CarrierTerminationDate		= I.CarrierTerminationDate,
			ProdOptCovTerminationDate	= I.ProdOptCovTerminationDate,
			CoverageCostChangeDate		= I.CoverageCostChangeDate,
			PseudoSSN					= I.PseudoSSN,
			eeElectionTypeID			= I.eeElectionTypeID,
			eeEventID					= I.eeEventID,
			EventDate					= I.EventDate,
			PCPName1					= I.PCPName1,
			PCPName2					= I.PCPName2,
			EstPCP1Patient				= I.EstPCP1Patient,
			EstPCP2Patient				= I.EstPCP2Patient,
			AssignmentDate				= I.AssignmentDate,
			GoalAmount					= I.GoalAmount,
			PayPeriodCostPre			= I.PayPeriodCostPre,
			PayPeriodCostPost			= I.PayPeriodCostPost,
			MonthlyCostPre				= I.MonthlyCostPre,
			MonthlyCostPost				= I.MonthlyCostPost,
			MonthlyPremium				= I.MonthlyPremium,
			Volume						= I.Volume,
			EmployerKey					= I.EmployerKey,
			eeApprovalFlagID			= I.eeApprovalFlagID,
			ApprovedBy					= I.ApprovedBy,
			ApprovalDate				= I.ApprovalDate,
			RejectionReason				= I.RejectionReason,
			ProofDocument				= I.ProofDocument,
			ProofSubmissionDate			= I.ProofSubmissionDate,
			ProofRequiredDate			= I.ProofRequiredDate,
			Rate						= I.Rate,
			RatePer						= I.RatePer,
			TaxFlag						= I.TaxFlag,	 					
			BillingCode					= I.BillingCode,
			ConfirmationFlag			= I.ConfirmationFlag,
			ConfirmationDateTime		= I.ConfirmationDateTime,
			ReasonID					= I.ReasonID,
			ReasonText					= I.ReasonText,
			PriorCoverageMonth			= I.PriorCoverageMonth,
			DataChangeDate				= I.DataChangeDate,
			AuditLogonID				= I.AuditLogonID ,
			OriginalVolume				= I.OriginalVolume,
			VolumeAge					= I.VolumeAge,
			FastAppStatusFlag			= I.FastAppStatusFlag
		From NextYearPendingPersCoverage nyppc 
		Inner Join Inserted I 
			On	nyppc.PersonsCoverageID	= I.PersonsCoverageID 
			And nyppc.eeElectionTypeID	= I.eeElectionTypeID
	END
GO



