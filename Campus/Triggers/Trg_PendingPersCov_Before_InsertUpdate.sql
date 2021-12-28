if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_PendingPersCov_Before_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_PendingPersCov_Before_InsertUpdate]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_PendingPersCov_Before_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_PendingPersCov_Before_Insert]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_PendingPersCov_Before_Insert ON dbo.PendingPersCoverage 
INSTEAD OF INSERT 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:	TerminationAssignmentDate
CAMPUS VERSION: 5.0 Patch C
DATE CREATED:	[08/20/2003]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
11/10/2003	yogesh			changed for scalability and processing logic.
12/4/2003	yogesh			changed date format
___________________________________________________________________________________________________________________
1/30/2004	subhash		#5514 CoverageCostChangeDate is same as CoverageChangeDate or later (can not be before)
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
3/18/2004	yogesh		added FAST_FORWARD to the cursor
9/22/2004	subhash		included AppPersonRecordID exists check for TD #1692
2/4/2005	Carlis		Release 6.5 - Added functionality for eeApprovalFlag = 3
7/25/2005	yogesh		added the FastAppStatusFlag to the update and insert statement
10/3/2005	Carlis		TD #4807 - Pending Payment records not moving correctly.
02/27/2008	BViall		TD #8439 - Added Trigger Bypass code
07/07/2008	BViall		separated [trg_PendingPersCov_Before_InsertUpdate] into [Trg_PendingPersCov_Before_Insert] and [Trg_PendingPersCov_Before_Update]
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
--------------------------------------------------------------------------------------------------------------------------------------------*/

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @PPRID int, @CED smalldatetime, @TADate smalldatetime, @ADate smalldatetime, @CCD smalldatetime,@RecordCount int, @CovCostCngDt smalldatetime
		Declare @DBTADate smalldatetime, @DBADate smalldatetime, @APRID int, @eeApprovalFlagID int, @eeApprovalFlagIDNew int
		BEGIN
			SET NOCOUNT ON
		select @RecordCount = count(*) from Inserted

		if @RecordCount = 1
			BEGIN
				Select @PPRID = PendingPersRecordID ,@CCD = CoverageChangeDate,@CED =  CoverageEndDate,@TADate =  TerminationAssignmentDate,
					@ADate = AssignmentDate, @CovCostCngDt = CoverageCostChangeDate, @APRID = AppPersonRecordID from Inserted	
				Process_PendingCvg

			END
		Else if @RecordCount > 1
			BEGIN
				Declare Csr_PendingPersCov_before_Cursor Cursor FAST_FORWARD for 
					Select PendingPersRecordID ,CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate, AssignmentDate, CoverageCostChangeDate, AppPersonRecordID from Inserted
			

				Open  Csr_PendingPersCov_before_Cursor
				Fetch Next from Csr_PendingPersCov_before_Cursor into @PPRID,@CCD,@CED,@TADate,@ADate, @CovCostCngDt, @APRID

				While @@Fetch_Status = 0
					BEGIN
						goto Process_PendingCvg
		NextRecord:		
						Fetch Next from Csr_PendingPersCov_before_Cursor into @PPRID,@CCD,@CED,@TADate,@ADate, @CovCostCngDt, @APRID
					END

				close Csr_PendingPersCov_before_Cursor
				deallocate Csr_PendingPersCov_before_Cursor
				goto EndResult
			END

		Process_PendingCvg:
			BEGIN
				Set @DBTADate = Null
				Set @DBADate = Null
				

				if  (@CED is NOT NULL) and (@CED < @CCD)
					Set @CED  =@CCD
				if ( (convert(smalldatetime,@CovCostCngDt,101) < convert(smalldatetime,@CCD,101)) OR (@CovCostCngDt IS NULL) )
				begin
					Set @CovCostCngDt = @CCD
				end

				Set @CovCostCngDt = convert(varchar, @CovCostCngDt,101)
				If Not Exists(select * from AppPersonCoverage where AppPersonRecordID = @APRID)
					begin
						set @APRID = 0
					end		

				if exists (Select * from PendingPersCoverage Where PendingPersRecordID  = @PPRID)
					BEGIN
						-- UPDATE
						Select @DBTADate  = TerminationAssignmentDate , @DBADate  = AssignmentDate from PendingPersCoverage Where PendingPersRecordID  = @PPRID
						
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
							Set  ppc.PersonsCoverageID	 = I.PersonsCoverageID,
	 							ppc.PersonsID	 = I.PersonsID,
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
	 							ppc.ProcessFlag	 = I.ProcessFlag,
	 							ppc.TaxFlag	 = I.TaxFlag,	 					
	 							ppc.BillingCode	 = I.BillingCode,
	 							ppc.ReasonID	 = I.ReasonID,
	 							ppc.ReasonText	 = I.ReasonText,
	 							ppc.AppPersonRecordID  = @APRID,
	 							ppc.PriorCoverageMonth	 = I.PriorCoverageMonth,
	 							ppc.DataChangeDate = i.DataChangeDate,
								ppc.AuditLogonID	 = I.AuditLogonID,
								ppc.OriginalVolume = i.OriginalVolume,
								ppc.VolumeAge = i.VolumeAge,
								ppc.FastAppStatusFlag = i.FastAppStatusFlag
								from PendingPersCoverage ppc INNER JOIN Inserted I on 
								ppc.PendingPersRecordID  = I.PendingPersRecordID
								Where I.PendingPersRecordID = @PPRID
					END
				Else
					BEGIN
						-- INSERT
						if @CED is NOT NULL and @TADate is NULL
							Set @TADate = convert(smalldatetime,getdate(),101)

						if @CED IS NULL and @TADate is NOT NULL
							Set @TADate = null
					
						 INSERT INTO PendingPersCoverage 
						 (PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
						 AuditLogonID,OriginalVolume,VolumeAge,FastAppStatusFlag)
						 Select PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,@CED,@TADate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,@CovCostCngDt,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,@APRID,PriorCoverageMonth,DataChangeDate,
						 AuditLogonID,OriginalVolume,VolumeAge,0 from Inserted where PendingPersRecordID = @PPRID
		 
					END
					
					if @RecordCount > 1
						GOTO NextRecord
			END
		EndResult:
		END

	END
ELSE
	-- Trigger Bypass
	BEGIN
		INSERT INTO PendingPersCoverage 
			(PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
			CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
			ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
			EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
			MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
			ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
			AuditLogonID,OriginalVolume,VolumeAge,FastAppStatusFlag)
		SELECT PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
			CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
			ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
			EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
			MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
			ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
			AuditLogonID,OriginalVolume,VolumeAge,FastAppStatusFlag
		FROM Inserted
	END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_PendingPersCov_Before_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_PendingPersCov_Before_Update]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_PendingPersCov_Before_Update ON dbo.PendingPersCoverage 
INSTEAD OF UPDATE 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:	TerminationAssignmentDate
CAMPUS VERSION: 5.0 Patch C
DATE CREATED:	[08/20/2003]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
11/10/2003	yogesh			changed for scalability and processing logic.
12/4/2003	yogesh			changed date format
___________________________________________________________________________________________________________________
1/30/2004	subhash		#5514 CoverageCostChangeDate is same as CoverageChangeDate or later (can not be before)
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
3/18/2004	yogesh		added FAST_FORWARD to the cursor
9/22/2004	subhash		included AppPersonRecordID exists check for TD #1692
2/4/2005	Carlis		Release 6.5 - Added functionality for eeApprovalFlag = 3
7/25/2005	yogesh		added the FastAppStatusFlag to the update and insert statement
10/3/2005	Carlis		TD #4807 - Pending Payment records not moving correctly.
02/27/2008	BViall		TD #8439 - Added Trigger Bypass code
07/07/2008	BViall		separated [trg_PendingPersCov_Before_InsertUpdate] into [Trg_PendingPersCov_Before_Insert] and [Trg_PendingPersCov_Before_Update]
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
--------------------------------------------------------------------------------------------------------------------------------------------*/

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @PPRID int, @CED smalldatetime, @TADate smalldatetime, @ADate smalldatetime, @CCD smalldatetime,@RecordCount int, @CovCostCngDt smalldatetime
		Declare @DBTADate smalldatetime, @DBADate smalldatetime, @APRID int, @eeApprovalFlagID int, @eeApprovalFlagIDNew int
		BEGIN
			SET NOCOUNT ON
		select @RecordCount = count(*) from Inserted

		if @RecordCount = 1
			BEGIN
				Select @PPRID = PendingPersRecordID ,@CCD = CoverageChangeDate,@CED =  CoverageEndDate,@TADate =  TerminationAssignmentDate,
					@ADate = AssignmentDate, @CovCostCngDt = CoverageCostChangeDate, @APRID = AppPersonRecordID from Inserted	
				Process_PendingCvg

			END
		Else if @RecordCount > 1
			BEGIN
				Declare Csr_PendingPersCov_before_Cursor Cursor FAST_FORWARD for 
					Select PendingPersRecordID ,CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate, AssignmentDate, CoverageCostChangeDate, AppPersonRecordID from Inserted
			

				Open  Csr_PendingPersCov_before_Cursor
				Fetch Next from Csr_PendingPersCov_before_Cursor into @PPRID,@CCD,@CED,@TADate,@ADate, @CovCostCngDt, @APRID

				While @@Fetch_Status = 0
					BEGIN
						goto Process_PendingCvg
		NextRecord:		
						Fetch Next from Csr_PendingPersCov_before_Cursor into @PPRID,@CCD,@CED,@TADate,@ADate, @CovCostCngDt, @APRID
					END

				close Csr_PendingPersCov_before_Cursor
				deallocate Csr_PendingPersCov_before_Cursor
				goto EndResult
			END

		Process_PendingCvg:
			BEGIN
				Set @DBTADate = Null
				Set @DBADate = Null
				

				if  (@CED is NOT NULL) and (@CED < @CCD)
					Set @CED  =@CCD
				if ( (convert(smalldatetime,@CovCostCngDt,101) < convert(smalldatetime,@CCD,101)) OR (@CovCostCngDt IS NULL) )
				begin
					Set @CovCostCngDt = @CCD
				end

				Set @CovCostCngDt = convert(varchar, @CovCostCngDt,101)
				If Not Exists(select * from AppPersonCoverage where AppPersonRecordID = @APRID)
					begin
						set @APRID = 0
					end		

				if exists (Select * from PendingPersCoverage Where PendingPersRecordID  = @PPRID)
					BEGIN
						-- UPDATE
						Select @DBTADate  = TerminationAssignmentDate , @DBADate  = AssignmentDate from PendingPersCoverage Where PendingPersRecordID  = @PPRID
						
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
							Set  ppc.PersonsCoverageID	 = I.PersonsCoverageID,
	 							ppc.PersonsID	 = I.PersonsID,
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
	 							ppc.ProcessFlag	 = I.ProcessFlag,
	 							ppc.TaxFlag	 = I.TaxFlag,	 					
	 							ppc.BillingCode	 = I.BillingCode,
	 							ppc.ReasonID	 = I.ReasonID,
	 							ppc.ReasonText	 = I.ReasonText,
	 							ppc.AppPersonRecordID  = @APRID,
	 							ppc.PriorCoverageMonth	 = I.PriorCoverageMonth,
	 							ppc.DataChangeDate = i.DataChangeDate,
								ppc.AuditLogonID	 = I.AuditLogonID,
								ppc.OriginalVolume = i.OriginalVolume,
								ppc.VolumeAge = i.VolumeAge,
								ppc.FastAppStatusFlag = i.FastAppStatusFlag
								from PendingPersCoverage ppc INNER JOIN Inserted I on 
								ppc.PendingPersRecordID  = I.PendingPersRecordID
								Where I.PendingPersRecordID = @PPRID
					END
				Else
					BEGIN
						-- INSERT
						if @CED is NOT NULL and @TADate is NULL
							Set @TADate = convert(smalldatetime,getdate(),101)

						if @CED IS NULL and @TADate is NOT NULL
							Set @TADate = null
					
						 INSERT INTO PendingPersCoverage 
						 (PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,AppPersonRecordID,PriorCoverageMonth,DataChangeDate,
						 AuditLogonID,OriginalVolume,VolumeAge,FastAppStatusFlag)
						 Select PendingPersRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,@CED,@TADate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,@CovCostCngDt,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,ProcessFlag,TaxFlag,BillingCode,ReasonID,ReasonText,@APRID,PriorCoverageMonth,DataChangeDate,
						 AuditLogonID,OriginalVolume,VolumeAge,0 from Inserted where PendingPersRecordID = @PPRID
		 
					END
					
					if @RecordCount > 1
						GOTO NextRecord
			END
		EndResult:
			END

	END
ELSE
	-- Trigger Bypass
	BEGIN
		Update ppc
		Set ppc.PersonsCoverageID			= I.PersonsCoverageID,
			ppc.PersonsID					= I.PersonsID,
			ppc.ProductsID					= I.ProductsID,
			ppc.OptionsID					= I.OptionsID,
			ppc.EmployersID					= I.EmployersID,
			ppc.eeCoverageLevelsID			= I.eeCoverageLevelsID,
			ppc.CoverageBeginDate			= I.CoverageBeginDate,
			ppc.CoverageChangeDate			= I.CoverageChangeDate,
			ppc.CoverageEndDate				= I.CoverageEndDate,
			ppc.TerminationAssignmentDate	= I.TerminationAssignmentDate,
			ppc.ProductStartDate			= I.ProductStartDate,
			ppc.CarrierStartDate			= I.CarrierStartDate,
			ppc.CarrierTerminationDate		= I.CarrierTerminationDate,
			ppc.ProdOptCovTerminationDate	= I.ProdOptCovTerminationDate,
			ppc.CoverageCostChangeDate		= I.CoverageCostChangeDate,
			ppc.PseudoSSN					= I.PseudoSSN,
			ppc.eeElectionTypeID			= I.eeElectionTypeID,
			ppc.eeEventID					= I.eeEventID,
			ppc.EventDate					= I.EventDate,
			ppc.PCPName1					= I.PCPName1,
			ppc.PCPName2					= I.PCPName2,
			ppc.EstPCP1Patient				= I.EstPCP1Patient,
			ppc.EstPCP2Patient				= I.EstPCP2Patient,
			ppc.AssignmentDate				= I.AssignmentDate,
			ppc.GoalAmount					= I.GoalAmount,
			ppc.PayPeriodCostPre			= I.PayPeriodCostPre,
			ppc.PayPeriodCostPost			= I.PayPeriodCostPost,
			ppc.MonthlyCostPre				= I.MonthlyCostPre,
			ppc.MonthlyCostPost				= I.MonthlyCostPost,
			ppc.MonthlyPremium				= I.MonthlyPremium,
			ppc.Volume						= I.Volume,
			ppc.EmployerKey					= I.EmployerKey,
			ppc.eeApprovalFlagID			= I.eeApprovalFlagID,
			ppc.ApprovedBy					= I.ApprovedBy,
			ppc.ApprovalDate				= I.ApprovalDate,
			ppc.RejectionReason				= I.RejectionReason,
			ppc.ProofDocument				= I.ProofDocument,
			ppc.ProofSubmissionDate			= I.ProofSubmissionDate,
			ppc.ProofRequiredDate			= I.ProofRequiredDate,
			ppc.Rate						= I.Rate,
			ppc.RatePer						= I.RatePer,
			ppc.ProcessFlag					= I.ProcessFlag,
			ppc.TaxFlag						= I.TaxFlag,	 					
			ppc.BillingCode					= I.BillingCode,
			ppc.ReasonID					= I.ReasonID,
			ppc.ReasonText					= I.ReasonText,
			ppc.AppPersonRecordID			= I.AppPersonRecordID,
			ppc.PriorCoverageMonth			= I.PriorCoverageMonth,
			ppc.DataChangeDate				= I.DataChangeDate,
			ppc.AuditLogonID				= I.AuditLogonID,
			ppc.OriginalVolume				= I.OriginalVolume,
			ppc.VolumeAge					= I.VolumeAge,
			ppc.FastAppStatusFlag			= I.FastAppStatusFlag
		From	PendingPersCoverage ppc 
		Inner Join Inserted I 
			On	ppc.PendingPersRecordID = I.PendingPersRecordID
	END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO





