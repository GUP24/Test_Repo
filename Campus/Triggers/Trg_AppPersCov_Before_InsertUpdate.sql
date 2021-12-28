if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_AppPersCov_Before_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_AppPersCov_Before_InsertUpdate]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_AppPersCov_Before_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_AppPersCov_Before_Insert]
GO

CREATE TRIGGER Trg_AppPersCov_Before_Insert ON dbo.AppPersonCoverage 
INSTEAD OF INSERT 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:	TerminationAssignmentDate
CAMPUS VERSION: 5.0 Patch C
DATE CREATED:	[08/20/2003]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________________________
1/30/2004	subhash		#5514 CoverageCostChangeDate is same as CoverageChangeDate or later (can not be before)
2/20/2004	yogesh			added flex related changes to the trigger
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
3/18/2004	yogesh		changed cursor type to FAST_FORWARD
12/30/2004	subhash		Proj 60-11 QLE Approval Data Expansion; AppDep Cov Records updated for new date
1/20/2004	subhash		EventID could be different on APC and ADC records (CRC), removed that condition from Where clause
2/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		separated [trg_AppPersCov_Before_InsertUpdate] into [Trg_AppPersCov_Before_Insert] and [Trg_AppPersCov_Before_Update]
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @APCRID int, @CED smalldatetime, @TADate smalldatetime, @ADate smalldatetime, @CCD smalldatetime 

		Declare @DBTADate smalldatetime, @DBADate smalldatetime

		Declare @CovCostCngDt smalldatetime, @PersCovID int, @PersID int, @ProdID int, @eeAppFlagID int, @MultipleAppRecordID int

		Declare @eeEventID int, @ApprovedBy int, @ApprovalDate smalldatetime, @AuditLogonID int, @CCD_d smalldatetime

		Declare Csr_AppPersCov_before_Cursor Cursor FAST_FORWARD for 
			Select 	AppPersonRecordID,CoverageChangeDate,CoverageEndDate, TerminationAssignmentDate, AssignmentDate, CoverageCostChangeDate, 
				eeEventID, ApprovedBy, ApprovalDate, AuditLogonID, PersonsCoverageID, PersonsID, ProductsID, eeApprovalFlagID 
			from 	Inserted			

		Open  Csr_AppPersCov_before_Cursor
		Fetch Next from Csr_AppPersCov_before_Cursor  into @APCRID,@CCD,@CED,@TADate,@ADate,@CovCostCngDt,
								@eeEventID,@ApprovedBy,@ApprovalDate,@AuditLogonID, @PersCovID, @PersID, @ProdID, @eeAppFlagID

		While @@Fetch_Status = 0
			BEGIN
				select 	@MultipleAppRecordID = AppPersonRecordID 
				from 	AppPersonCoverage 
				Where 	PersonsID = @PersID 
					and ProductsID = @ProdID
					and eeApprovalFlagID = 1
					and datediff(day,CoverageChangeDate, @CCD) = 0
					and AppPersonRecordID <> @APCRID

				If (@MultipleAppRecordID is Not Null and @MultipleAppRecordID > 0 and @eeAppFlagID = 1)
					begin
						--Delete from BeneficiaryCoveragePercents where personsid = @PersID and ProductsID = @ProdID
						Delete from AppDependentCoverage Where AppPersonRecordID = @MultipleAppRecordID and eeApprovalFlagID = 1
						Delete from AppPersonCoverage where AppPersonRecordID = @MultipleAppRecordID
					
						set @MultipleAppRecordID = NULL
					end

				Set @DBTADate = null
				Set @DBADate = null
				
				if (@CED IS NOT NULL) and (@CED < @CCD)
					Set @CED = @CCD

				if ( (convert(smalldatetime,@CovCostCngDt,101) < convert(smalldatetime,@CCD,101)) OR (@CovCostCngDt IS NULL) )
				begin
					Set @CovCostCngDt = @CCD
				end

				Set @CovCostCngDt = convert(varchar, @CovCostCngDt,101)
					
				if exists (Select * from AppPersonCoverage Where AppPersonRecordID  = @APCRID)
					BEGIN
						-- UPDATE
						Select @DBTADate  = TerminationAssignmentDate , @DBADate  = AssignmentDate, @CCD_d = CoverageChangeDate from AppPersonCoverage Where AppPersonRecordID  = @APCRID
						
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

						If ( select count(*) from AppDependentCoverage Where AppPersonRecordID = @APCRID 
							And (datediff(d,CoverageBeginDate,@CCD_d) = 0 OR datediff(d,CoverageEndDate,@CCD_d) >= 0) ) > 0
							Begin

								UPDATE AppDependentCoverage
								SET CoverageBeginDate = (Case
											WHEN CoverageEndDate IS NULL THEN CASE 
															WHEN datediff(d,CoverageBeginDate,@CCD_d) = 0 THEN @CCD
															ELSE CoverageBeginDate
															END
											ELSE CoverageBeginDate
											END),
								
								CoverageChangeDate = (Case
											WHEN CoverageEndDate IS NULL THEN CASE 
															WHEN datediff(d,CoverageChangeDate,@CCD_d) = 0 THEN @CCD
															ELSE CoverageChangeDate
															END
											ELSE CoverageChangeDate
											END),
								CoverageEndDate = (Case
											WHEN CoverageEndDate IS NOT NULL THEN CASE 
																WHEN datediff(d,CoverageEndDate,@CCD_d) = 0 THEN @CCD
																WHEN datediff(d,CoverageEndDate,@CCD_d) = 1 THEN dateadd(d,-1,@CCD)
																ELSE CoverageEndDate
																END
											ELSE CoverageEndDate
											END),
								eeElectionTypeID = 17,
								ApprovedBY = @ApprovedBy,
								ApprovalDate = @ApprovalDate,
								AuditLogonID = @AuditLogonID
								WHERE AppPersonRecordID = @APCRID 
							End

						Update apc
							Set  apc.PersonsCoverageID	 = I.PersonsCoverageID,
	 							apc.PersonsID	 = I.PersonsID,
	 							apc.ProductsID	 = I.ProductsID,
	 							apc.OptionsID	 = I.OptionsID,
	 							apc.EmployersID	 = I.EmployersID,
	 							apc.eeCoverageLevelsID	 = I.eeCoverageLevelsID,
	 							apc.CoverageBeginDate	 = I.CoverageBeginDate,
	 							apc.CoverageChangeDate	 = I.CoverageChangeDate,
	 							apc.CoverageEndDate	 = I.CoverageEndDate,
	 							apc.TerminationAssignmentDate	 = @TADate,
	 							apc.ProductStartDate	 = I.ProductStartDate,
	 							apc.CarrierStartDate	 = I.CarrierStartDate,
	 							apc.CarrierTerminationDate	 = I.CarrierTerminationDate,
	 							apc.ProdOptCovTerminationDate	 = I.ProdOptCovTerminationDate,
	 							apc.CoverageCostChangeDate	 = @CovCostCngDt,
	 							apc.PseudoSSN	 = I.PseudoSSN,
	 							apc.eeElectionTypeID	 = I.eeElectionTypeID,
	 							apc.eeEventID	 = I.eeEventID,
	 							apc.EventDate	 = I.EventDate,
	 							apc.PCPName1	 = I.PCPName1,
	 							apc.PCPName2	 = I.PCPName2,
	 							apc.EstPCP1Patient	 = I.EstPCP1Patient,
	 							apc.EstPCP2Patient	 = I.EstPCP2Patient,
	 							apc.AssignmentDate	 = @ADate,
	 							apc.GoalAmount	 = I.GoalAmount,
	 							apc.PayPeriodCostPre	 = I.PayPeriodCostPre,
	 							apc.PayPeriodCostPost	 = I.PayPeriodCostPost,
	 							apc.MonthlyCostPre	 = I.MonthlyCostPre,
	 							apc.MonthlyCostPost	 = I.MonthlyCostPost,
	 							apc.MonthlyPremium	 = I.MonthlyPremium,
	 							apc.Volume	 = I.Volume,
	 							apc.EmployerKey	 = I.EmployerKey,
	 							apc.eeApprovalFlagID	 = I.eeApprovalFlagID,
	 							apc.ApprovedBy	 = I.ApprovedBy,
	 							apc.ApprovalDate	 = I.ApprovalDate,
	 							apc.RejectionReason	 = I.RejectionReason,
	 							apc.ProofDocument	 = I.ProofDocument,
	 							apc.ProofSubmissionDate	 = I.ProofSubmissionDate,
	 							apc.ProofRequiredDate	 = I.ProofRequiredDate,
	 							apc.Rate	 = I.Rate,
	 							apc.RatePer	 = I.RatePer,
	 							apc.PendingFlag	 = I.PendingFlag,
	 							apc.SaveOrder	 = I.SaveOrder,
	 							apc.TaxFlag	 = I.TaxFlag,
	 							apc.BillingCode	 = I.BillingCode,
	 							apc.ReasonID	 = I.ReasonID,
	 							apc.ReasonText	 = I.ReasonText,
	 							apc.PriorCoverageMonth	 = I.PriorCoverageMonth,
	 							apc.DataChangeDate = getdate(),
								apc.AuditLogonID	 = I.AuditLogonID,
								apc.FlexCreditRecordID = I.FlexCreditRecordID,
								apc.ExcessCreditRecordID = I.ExcessCreditRecordID,
								apc.Credits = I.Credits,
								apc.OriginalVolume = I.OriginalVolume,
								apc.VolumeAge = I.VolumeAge,
								apc.PaidThroughDate = I.PaidThroughDate
								from AppPersonCoverage apc INNER JOIN Inserted I on 
								apc.AppPersonRecordID  = I.AppPersonRecordID
								Where I.AppPersonRecordID = @APCRID
					END
				Else
					BEGIN
						-- INSERT
						if @CED is NOT NULL and @TADate is NULL
							Set @TADate = getdate()

						if @CED IS NULL and @TADate is NOT NULL
							Set @TADate = null
					
						 INSERT INTO AppPersonCoverage 
						 (AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,GoalAmount,PayPeriodCostPre,PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,PendingFlag,SaveOrder,TaxFlag,BillingCode,ReasonID,ReasonText,PriorCoverageMonth,
						 DataChangeDate, AuditLogonID,FlexCreditRecordID,ExcessCreditRecordID,Credits,OriginalVolume,VolumeAge,PaidThroughDate)
						 Select AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
						 CoverageChangeDate,CoverageEndDate,@TADate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
						 ProdOptCovTerminationDate,@CovCostCngDt,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
						 EstPCP1Patient,EstPCP2Patient,AssignmentDate,GoalAmount,PayPeriodCostPre,PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,
						 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
						 ProofRequiredDate,Rate,RatePer,PendingFlag,SaveOrder,TaxFlag,BillingCode,ReasonID,ReasonText,PriorCoverageMonth,
						 getdate(), AuditLogonID,NULL,NULL,Credits,OriginalVolume,VolumeAge,PaidThroughDate
						 from Inserted where AppPersonRecordID = @APCRID
		 
					END

				Fetch Next from Csr_AppPersCov_before_Cursor  into @APCRID,@CCD,@CED,@TADate,@ADate,@CovCostCngDt,
								@eeEventID,@ApprovedBy,@ApprovalDate,@AuditLogonID, @PersCovID, @PersID, @ProdID, @eeAppFlagID

			END

		close Csr_AppPersCov_before_Cursor
		deallocate Csr_AppPersCov_before_Cursor

	END
ELSE		
	-- Trigger Bypass
	BEGIN
		INSERT INTO AppPersonCoverage 
			 (AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
			 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
			 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
			 EstPCP1Patient,EstPCP2Patient,AssignmentDate,GoalAmount,PayPeriodCostPre,PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,
			 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
			 ProofRequiredDate,Rate,RatePer,PendingFlag,SaveOrder,TaxFlag,BillingCode,ReasonID,ReasonText,PriorCoverageMonth,
			 DataChangeDate, AuditLogonID,FlexCreditRecordID,ExcessCreditRecordID,Credits,OriginalVolume,VolumeAge,PaidThroughDate)
		Select AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
			 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
			 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
			 EstPCP1Patient,EstPCP2Patient,AssignmentDate,GoalAmount,PayPeriodCostPre,PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,
			 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
			 ProofRequiredDate,Rate,RatePer,PendingFlag,SaveOrder,TaxFlag,BillingCode,ReasonID,ReasonText,PriorCoverageMonth,
			 DataChangeDate, AuditLogonID,FlexCreditRecordID,ExcessCreditRecordID,Credits,OriginalVolume,VolumeAge,PaidThroughDate
		From Inserted
	END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_AppPersCov_Before_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_AppPersCov_Before_Update]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_AppPersCov_Before_Update ON dbo.AppPersonCoverage 
INSTEAD OF UPDATE 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:	TerminationAssignmentDate
CAMPUS VERSION: 5.0 Patch C
DATE CREATED:	[08/20/2003]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________________________
1/30/2004	subhash		#5514 CoverageCostChangeDate is same as CoverageChangeDate or later (can not be before)
2/20/2004	yogesh			added flex related changes to the trigger
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
3/18/2004	yogesh		changed cursor type to FAST_FORWARD
12/30/2004	subhash		Proj 60-11 QLE Approval Data Expansion; AppDep Cov Records updated for new date
1/20/2004	subhash		EventID could be different on APC and ADC records (CRC), removed that condition from Where clause
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		separated [trg_AppPersCov_Before_InsertUpdate] into [Trg_AppPersCov_Before_Insert] and [Trg_AppPersCov_Before_Update]
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
1/29/2010	Subhash		QC#10526: Validate HD coverage termination for HSA coverage termination
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		Declare @APCRID int, @CED smalldatetime, @TADate smalldatetime, @ADate smalldatetime, @CCD smalldatetime 

		Declare @DBTADate smalldatetime, @DBADate smalldatetime

		Declare @CovCostCngDt smalldatetime, @PersCovID int, @PersID int, @ProdID int, @eeAppFlagID int, @MultipleAppRecordID int

		Declare @eeEventID int, @ApprovedBy int, @ApprovalDate smalldatetime, @AuditLogonID int, @CCD_d smalldatetime, @OptionsID int, @UpdateFlag tinyint

		Declare Csr_AppPersCov_before_Cursor Cursor FAST_FORWARD for 
			Select 	AppPersonRecordID,CoverageChangeDate,CoverageEndDate, TerminationAssignmentDate, AssignmentDate, CoverageCostChangeDate, 
				eeEventID, ApprovedBy, ApprovalDate, AuditLogonID, PersonsCoverageID, PersonsID, ProductsID, eeApprovalFlagID, OptionsID, 1
			from 	Inserted			

		Open  Csr_AppPersCov_before_Cursor
		Fetch Next from Csr_AppPersCov_before_Cursor  into @APCRID,@CCD,@CED,@TADate,@ADate,@CovCostCngDt,
								@eeEventID,@ApprovedBy,@ApprovalDate,@AuditLogonID, @PersCovID, @PersID, @ProdID, @eeAppFlagID, @OptionsID, @UpdateFlag

		While @@Fetch_Status = 0
			BEGIN
				select 	@MultipleAppRecordID = AppPersonRecordID 
				from 	AppPersonCoverage 
				Where 	PersonsID = @PersID 
					and ProductsID = @ProdID
					and eeApprovalFlagID = 1
					and datediff(day,CoverageChangeDate, @CCD) = 0
					and AppPersonRecordID <> @APCRID

				If (@MultipleAppRecordID is Not Null and @MultipleAppRecordID > 0 and @eeAppFlagID = 1)
					begin
						--Delete from BeneficiaryCoveragePercents where personsid = @PersID and ProductsID = @ProdID
						Delete from AppDependentCoverage Where AppPersonRecordID = @MultipleAppRecordID and eeApprovalFlagID = 1
						Delete from AppPersonCoverage where AppPersonRecordID = @MultipleAppRecordID
					
						set @MultipleAppRecordID = NULL
					end

				if ((@CED is NOT NULL) And Exists( select * from DependencyProducts dp
														inner join products pr on dp.PrimaryProductID = pr.ProductsID
														inner join products pr2 on dp.DependencyProductID = pr2.ProductsID
														inner join options o2 on dp.DependencyOptionsID = o2.OptionsID
													where dp.PrimaryProductID = @ProdID
														and dp.PrimaryOptionsID = @OptionsID
														and pr.eeProductTypeID = 14
														and o2.HighDeductibleFlag = 1
														and 1 in (select isnull(CoverageEndDate, 1) from apppersoncoverage apc where apc.productsID = dp.DependencyProductID and apc.OptionsID = dp.DependencyOptionsID and apc.personsid = @PersID
																	UNION
																	select isnull(CoverageEndDate,1) from personcoverage pc where pc.productsID = dp.DependencyProductID and pc.OptionsID = dp.DependencyOptionsID and pc.personsid = @PersID)
														)) -- HD coverage is active, keep HSA active

					set @UpdateFlag = 0

				if (@UpdateFlag = 1)
				begin

					Set @DBTADate = null
					Set @DBADate = null
					
					if (@CED IS NOT NULL) and (@CED < @CCD)
						Set @CED = @CCD

					if ( (convert(smalldatetime,@CovCostCngDt,101) < convert(smalldatetime,@CCD,101)) OR (@CovCostCngDt IS NULL) )
						Set @CovCostCngDt = @CCD
					
					Set @CovCostCngDt = convert(varchar, @CovCostCngDt,101)
						
					if exists (Select * from AppPersonCoverage Where AppPersonRecordID  = @APCRID)
						BEGIN
							-- UPDATE
							Select @DBTADate  = TerminationAssignmentDate , @DBADate  = AssignmentDate, @CCD_d = CoverageChangeDate from AppPersonCoverage Where AppPersonRecordID  = @APCRID
							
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

							If ( select count(*) from AppDependentCoverage Where AppPersonRecordID = @APCRID 
								And (datediff(d,CoverageBeginDate,@CCD_d) = 0 OR datediff(d,CoverageEndDate,@CCD_d) >= 0) ) > 0
								Begin

									UPDATE AppDependentCoverage
									SET CoverageBeginDate = (Case
												WHEN CoverageEndDate IS NULL THEN CASE 
																WHEN datediff(d,CoverageBeginDate,@CCD_d) = 0 THEN @CCD
																ELSE CoverageBeginDate
																END
												ELSE CoverageBeginDate
												END),
									
									CoverageChangeDate = (Case
												WHEN CoverageEndDate IS NULL THEN CASE 
																WHEN datediff(d,CoverageChangeDate,@CCD_d) = 0 THEN @CCD
																ELSE CoverageChangeDate
																END
												ELSE CoverageChangeDate
												END),
									CoverageEndDate = (Case
												WHEN CoverageEndDate IS NOT NULL THEN CASE 
																	WHEN datediff(d,CoverageEndDate,@CCD_d) = 0 THEN @CCD
																	WHEN datediff(d,CoverageEndDate,@CCD_d) = 1 THEN dateadd(d,-1,@CCD)
																	ELSE CoverageEndDate
																	END
												ELSE CoverageEndDate
												END),
									eeElectionTypeID = 17,
									ApprovedBY = @ApprovedBy,
									ApprovalDate = @ApprovalDate,
									AuditLogonID = @AuditLogonID
									WHERE AppPersonRecordID = @APCRID 
								End

							Update apc
								Set  apc.PersonsCoverageID	 = I.PersonsCoverageID,
	 								apc.PersonsID	 = I.PersonsID,
	 								apc.ProductsID	 = I.ProductsID,
	 								apc.OptionsID	 = I.OptionsID,
	 								apc.EmployersID	 = I.EmployersID,
	 								apc.eeCoverageLevelsID	 = I.eeCoverageLevelsID,
	 								apc.CoverageBeginDate	 = I.CoverageBeginDate,
	 								apc.CoverageChangeDate	 = I.CoverageChangeDate,
	 								apc.CoverageEndDate	 = I.CoverageEndDate,
	 								apc.TerminationAssignmentDate	 = @TADate,
	 								apc.ProductStartDate	 = I.ProductStartDate,
	 								apc.CarrierStartDate	 = I.CarrierStartDate,
	 								apc.CarrierTerminationDate	 = I.CarrierTerminationDate,
	 								apc.ProdOptCovTerminationDate	 = I.ProdOptCovTerminationDate,
	 								apc.CoverageCostChangeDate	 = @CovCostCngDt,
	 								apc.PseudoSSN	 = I.PseudoSSN,
	 								apc.eeElectionTypeID	 = I.eeElectionTypeID,
	 								apc.eeEventID	 = I.eeEventID,
	 								apc.EventDate	 = I.EventDate,
	 								apc.PCPName1	 = I.PCPName1,
	 								apc.PCPName2	 = I.PCPName2,
	 								apc.EstPCP1Patient	 = I.EstPCP1Patient,
	 								apc.EstPCP2Patient	 = I.EstPCP2Patient,
	 								apc.AssignmentDate	 = @ADate,
	 								apc.GoalAmount	 = I.GoalAmount,
	 								apc.PayPeriodCostPre	 = I.PayPeriodCostPre,
	 								apc.PayPeriodCostPost	 = I.PayPeriodCostPost,
	 								apc.MonthlyCostPre	 = I.MonthlyCostPre,
	 								apc.MonthlyCostPost	 = I.MonthlyCostPost,
	 								apc.MonthlyPremium	 = I.MonthlyPremium,
	 								apc.Volume	 = I.Volume,
	 								apc.EmployerKey	 = I.EmployerKey,
	 								apc.eeApprovalFlagID	 = I.eeApprovalFlagID,
	 								apc.ApprovedBy	 = I.ApprovedBy,
	 								apc.ApprovalDate	 = I.ApprovalDate,
	 								apc.RejectionReason	 = I.RejectionReason,
	 								apc.ProofDocument	 = I.ProofDocument,
	 								apc.ProofSubmissionDate	 = I.ProofSubmissionDate,
	 								apc.ProofRequiredDate	 = I.ProofRequiredDate,
	 								apc.Rate	 = I.Rate,
	 								apc.RatePer	 = I.RatePer,
	 								apc.PendingFlag	 = I.PendingFlag,
	 								apc.SaveOrder	 = I.SaveOrder,
	 								apc.TaxFlag	 = I.TaxFlag,
	 								apc.BillingCode	 = I.BillingCode,
	 								apc.ReasonID	 = I.ReasonID,
	 								apc.ReasonText	 = I.ReasonText,
	 								apc.PriorCoverageMonth	 = I.PriorCoverageMonth,
	 								apc.DataChangeDate = getdate(),
									apc.AuditLogonID	 = I.AuditLogonID,
									apc.FlexCreditRecordID = I.FlexCreditRecordID,
									apc.ExcessCreditRecordID = I.ExcessCreditRecordID,
									apc.Credits = I.Credits,
									apc.OriginalVolume = I.OriginalVolume,
									apc.VolumeAge = I.VolumeAge,
									apc.PaidThroughDate = I.PaidThroughDate
									from AppPersonCoverage apc INNER JOIN Inserted I on 
									apc.AppPersonRecordID  = I.AppPersonRecordID
									Where I.AppPersonRecordID = @APCRID
						END
					Else
						BEGIN
							-- INSERT
							if @CED is NOT NULL and @TADate is NULL
								Set @TADate = getdate()

							if @CED IS NULL and @TADate is NOT NULL
								Set @TADate = null
						
							 INSERT INTO AppPersonCoverage 
							 (AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
							 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
							 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
							 EstPCP1Patient,EstPCP2Patient,AssignmentDate,GoalAmount,PayPeriodCostPre,PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,
							 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
							 ProofRequiredDate,Rate,RatePer,PendingFlag,SaveOrder,TaxFlag,BillingCode,ReasonID,ReasonText,PriorCoverageMonth,
							 DataChangeDate, AuditLogonID,FlexCreditRecordID,ExcessCreditRecordID,Credits,OriginalVolume,VolumeAge,PaidThroughDate)
							 Select AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
							 CoverageChangeDate,CoverageEndDate,@TADate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
							 ProdOptCovTerminationDate,@CovCostCngDt,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
							 EstPCP1Patient,EstPCP2Patient,AssignmentDate,GoalAmount,PayPeriodCostPre,PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,
							 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
							 ProofRequiredDate,Rate,RatePer,PendingFlag,SaveOrder,TaxFlag,BillingCode,ReasonID,ReasonText,PriorCoverageMonth,
							 getdate(), AuditLogonID,NULL,NULL,Credits,OriginalVolume,VolumeAge,PaidThroughDate
							 from Inserted where AppPersonRecordID = @APCRID
			 
						END
				end -- @updateflag = 1

				Fetch Next from Csr_AppPersCov_before_Cursor  into @APCRID,@CCD,@CED,@TADate,@ADate,@CovCostCngDt,
								@eeEventID,@ApprovedBy,@ApprovalDate,@AuditLogonID, @PersCovID, @PersID, @ProdID, @eeAppFlagID, @OptionsID, @UpdateFlag

			END

		close Csr_AppPersCov_before_Cursor
		deallocate Csr_AppPersCov_before_Cursor

	END
ELSE		
	-- Trigger Bypass
	BEGIN
		Update apc
		Set apc.PersonsCoverageID			= I.PersonsCoverageID,
			apc.PersonsID					= I.PersonsID,
			apc.ProductsID					= I.ProductsID,
			apc.OptionsID					= I.OptionsID,
			apc.EmployersID					= I.EmployersID,
			apc.eeCoverageLevelsID			= I.eeCoverageLevelsID,
			apc.CoverageBeginDate			= I.CoverageBeginDate,
			apc.CoverageChangeDate			= I.CoverageChangeDate,
			apc.CoverageEndDate				= I.CoverageEndDate,
			apc.TerminationAssignmentDate	= I.TerminationAssignmentDate,
			apc.ProductStartDate			= I.ProductStartDate,
			apc.CarrierStartDate			= I.CarrierStartDate,
			apc.CarrierTerminationDate		= I.CarrierTerminationDate,
			apc.ProdOptCovTerminationDate	= I.ProdOptCovTerminationDate,
			apc.CoverageCostChangeDate		= I.CoverageCostChangeDate,
			apc.PseudoSSN					= I.PseudoSSN,
			apc.eeElectionTypeID			= I.eeElectionTypeID,
			apc.eeEventID					= I.eeEventID,
			apc.EventDate					= I.EventDate,
			apc.PCPName1					= I.PCPName1,
			apc.PCPName2					= I.PCPName2,
			apc.EstPCP1Patient				= I.EstPCP1Patient,
			apc.EstPCP2Patient				= I.EstPCP2Patient,
			apc.AssignmentDate				= I.AssignmentDate,
			apc.GoalAmount					= I.GoalAmount,
			apc.PayPeriodCostPre			= I.PayPeriodCostPre,
			apc.PayPeriodCostPost			= I.PayPeriodCostPost,
			apc.MonthlyCostPre				= I.MonthlyCostPre,
			apc.MonthlyCostPost				= I.MonthlyCostPost,
			apc.MonthlyPremium				= I.MonthlyPremium,
			apc.Volume						= I.Volume,
			apc.EmployerKey					= I.EmployerKey,
			apc.eeApprovalFlagID			= I.eeApprovalFlagID,
			apc.ApprovedBy					= I.ApprovedBy,
			apc.ApprovalDate				= I.ApprovalDate,
			apc.RejectionReason				= I.RejectionReason,
			apc.ProofDocument				= I.ProofDocument,
			apc.ProofSubmissionDate			= I.ProofSubmissionDate,
			apc.ProofRequiredDate			= I.ProofRequiredDate,
			apc.Rate						= I.Rate,
			apc.RatePer						= I.RatePer,
			apc.PendingFlag					= I.PendingFlag,
			apc.SaveOrder					= I.SaveOrder,
			apc.TaxFlag						= I.TaxFlag,
			apc.BillingCode					= I.BillingCode,
			apc.ReasonID					= I.ReasonID,
			apc.ReasonText					= I.ReasonText,
			apc.PriorCoverageMonth			= I.PriorCoverageMonth,
			apc.DataChangeDate				= I.DataChangeDate,
			apc.AuditLogonID				= I.AuditLogonID,
			apc.FlexCreditRecordID			= I.FlexCreditRecordID,
			apc.ExcessCreditRecordID		= I.ExcessCreditRecordID,
			apc.Credits						= I.Credits,
			apc.OriginalVolume				= I.OriginalVolume,
			apc.VolumeAge					= I.VolumeAge,
			apc.PaidThroughDate				= I.PaidThroughDate
		From	AppPersonCoverage apc 
		Inner Join Inserted I
			On	apc.AppPersonRecordID = I.AppPersonRecordID
	END


