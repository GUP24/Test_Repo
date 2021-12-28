if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Trg_AppPersCov_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[Trg_AppPersCov_InsertUpdate]
GO


SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_AppPersCov_InsertUpdate ON dbo.AppPersonCoverage 
FOR INSERT, UPDATE 
AS


/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		AppPersonCoverage Record Insert & Update
CAMPUS VERSION: x.x
DATE CREATED:	[Date}
AUTHOR: 	[PKumar}

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________________________
		sdarisipudi	verified, OK for Campus4.0
03/12/02	sdarisipudi	sdarisipudi  AuditLogonID passed into the trigger 'stp_email_insert_request'
08/11/2003	sdarisipudi	getdate() value is taken into local variable for date comparison with @CBD & @CCD
02/12/2004	yogesh		Added Credits field to the update and insert statements.
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
2/25/2004	sdarisipudi	For PType 11, AppLevel Records moved to Rejected Table when Benefit got rejected.
4/1/2004	sdarisipudi	PC record moved to EventPersonCoverage table during a Active event
4/6/2004	sdarisipudi	Beneficiary Coverage Percents cleanup check included when rejecting a coverage
4/20/2004	yogesh		added the coveragecostchangedate clause to the approval process
8/3/2004	subhash		EventID Added to Where clause conditions
9/2/2004	subhash		Future terminated benefits with same Cov eff date and End date are deleted on the same day; TD #143 (ttweb#5847)
9/7/2004	subhash		Missing PC tables fields are updated in update statement TD #1501
11/22/2004	subhash		Proj 60-11 QLE Approval Data Expansion, When modifying the related EOI record CCD, election type is assigned. TD #2709
1/20/2004	subhash		EventID could be different on APC and ADC records (CRC), removed that condition from Where clause
4/1/2005	steven			If condition failed for multiple pending elections.  Changed for TD3699.
5/23/2005	yogesh			changed the eeApprovalFlagID get, currently it gets this information from the AppPersonCoverage table. 
							This is causing the email process at the end of the trigger to fail. I am changing this to get the flag
							from the Inserted table. TD 3849
9/21/2005	yogesh		Email was not getting sent if the record was approved and was effective in the past as there was no data in the 
						AppPersonCoverage table to use. Changed the email logic to look at the inserted table to figure out the 
						information -- TD 4790
2/27/2008	BViall		Added Trigger Bypass code (TD #8439)
7/14/2009	Subhash		Future approved elections (if any) were rejected with Option Waiting Rules in Rel 9.08
1/29/2010	Subhash		QC#10526: Reset persons HSA contribution
						To avoid trigger recursion, if Exists condition was included at before multiple update statements.
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare @CBD smalldatetime,  @CCD smalldatetime,  @AppFlag int, @APRID int,  @PersonsID int,  @PCID int,  @ADRID int, @PendingFlag int, @AppFlag_old int, @eeEventID int, 
       	@CED smalldatetime,  @EmailDestination varchar(255), @ProductName varchar(50), @OptionName varchar(50), @PayPeriodCostPre varchar(20), @PayPeriodCostPost varchar(20),
       	@EmailTestFlag int, @EmployersID int, @EmployersLocationID int, @FirstName varchar(50), @LastName varchar(50), @CoverageName varchar(50), @EventDate smalldatetime,
       	@AuditLogonID int,  @eeElectionTYpeID int,  @EmailRequestID int,  @MaxAppRejID int, @RejectionReason varchar(200), @ApprovedBY int, @Approvaldate smalldatetime,
	@OptID_PC int, @CovID_PC int, @OptID_APC int, @CovID_APC int, @CarID_Old int, @CarID_New int, @TermDate smalldatetime,
	@CarrierTerminationDate smalldatetime, @ProdOptCovTerminationDate smalldatetime, @IsNewHire int, @ProductsID int,
	@CoverageCostChangeDate smalldatetime, @CovEndDt_PC smalldatetime, @CarTermDt_PC smalldatetime, @ProdOptCovTermDt_PC smalldatetime,
	@CED_deleted smalldatetime, @eeProductTypeID int, @optoutflag tinyint

--Select eeEventID from Inserted
Select @CBD=apc.CoverageBeginDate, @CCD=apc.CoverageChangeDate, @AppFlag=apc.eeApprovalFlagID, @APRID=apc.AppPersonRecordID, 
	@PersonsID=apc.PersonsID, @PCID=apc.PersonsCoverageID, @PendingFlag=apc.PendingFlag, @eeEventID=apc.eeEventID, 
	@CED=apc.CoverageEndDate, @PayPeriodCostPre = apc.PayPeriodCostPre, @PayPeriodCostPost = apc.PayPeriodCostPost,
	@Employersid = apc.EmployersID, @AuditLogonID = apc.AuditLogonID, @RejectionReason = apc.RejectionReason, 
	@ApprovedBY = apc.ApprovedBY, @Approvaldate = apc.ApprovalDate, @OptID_APC = apc.OptionsID, @CovID_APC = apc.eeCoverageLevelsID,
	@CarrierTerminationDate = apc.CarrierTerminationDate, @ProdOptCovTerminationDate = apc.ProdOptCovTerminationDate, @ProductsID = apc.ProductsID,
	@CoverageCostChangeDate = apc.CoverageCostChangeDate, @eeProductTypeID = pr.eeProductTypeID, @optoutflag = o.optoutflag 
        From AppPersonCoverage apc, Inserted I, products pr, options o
        Where apc.AppPersonRecordID = I.AppPersonRecordID
			and pr.productsid = apc.productsid
			and o.optionsid = apc.optionsid

--select 'appflag:', @AppFlag, ' CCD:', @CCD, ' CED:', @CED, ' AppRID:', @APRID, ' -- from AppPC table'
--Select @AppFlag = eeApprovalFlagID from Inserted
Select @AppFlag_old = eeApprovalFlagID, @CED_deleted = CoverageEndDate  From deleted
Set @TermDate = dateAdd(day,-1,@CCD)
-- Collect info needed for email, just in case
Select @ProductName = pr.ProductName, @OptionName = o.OptionName, @EmailDestination=p.Email,  @FirstName = p.FirstName, @LastName = p.LastName, 
	@EmployersLocationID = p.EmployersLocationID, @CoverageName = pcl.CoverageName From Products pr, Options o, Persons p, AppPersonCoverage apc, 
	optionsCoverageLevels pcl Where apc.AppPersonRecordID = @APRID and apc.PersonsID = p.PersonsID and apc.ProductsID = pr.ProductsID
	and apc.OptionsID = o.OptionsID and apc.eeCoverageLevelsID = pcl.eeCoverageLevelsID

Declare @curdate smalldatetime -- 8/11/03, SD #4643
set @curdate = getdate()

exec dbo.Stp_IsNewHire @PersonsID, @IsNewHire output

--    move to the personcoveragetable & check the depcoverage table
if ( (@CBD <= @curdate) and (@CCD <= @curdate) and (@AppFlag = 1)  and (@CoverageCostChangeDate <= @curdate) )
	BEGIN
	if (@CED is Not Null And datediff(dd, @CCD, @CED) = 0) --TD #143 (ttweb#5847)
		begin -- delete the coverage record
		
		-- Delete record from AppPersonCoverage table
        Delete From AppPersonCoverage Where AppPersonRecordID = @APRID
		-- Delete record form AppPersonsLevelCoverage table
		Delete From AppPersonsLevelCoverage where AppPersonCoverageID = @APRID and PersonsCoverageID = @PCID
		
		-- Delete associated Pending records
		Delete From PendingPersCoverage
		Where 	AppPersonRecordID = @APRID And PersonsCoverageID = @PCID And CoverageEndDate is Not Null
		                
	    -- Delete associated dependnets records
		Delete 	From AppDependentCoverage 
		Where 	AppPersonRecordID = @APRID And PersonsCoverageID = @PCID And CoverageEndDate is Not Null

		-- Delete associated personsHSAcontribution record
		Delete from AppPersonsHSAContribution Where AppPersonRecordID = @APRID and PersonsID = @PersonsID
		
		end
	else -- process moving App record to PC table
		begin
		if (exists(Select * From PersonCoverage Where PersonsCoverageID = @PCID))
			begin

			--If an Event is Active and there is no previous event coverage tracking record in EventPC table, 
			--then move current record into EventPC table and then process update PC record
			If (Exists(Select * from EventTracker Where PersonsID = @PersonsID And StatusFlag = 1) 
				And Not Exists(Select * from EventPersonCoverage Where PersonsCoverageID = @PCID)) --And @IsNewHire = 0
				Begin
				Insert into EventPersonCoverage
					Select 	PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,
						eeCoverageLevelsID,CoverageBeginDate,CoverageChangeDate,CoverageEndDate,
	                                        TerminationAssignmentDate,ProductStartDate,CarrierStartDate,
						CarrierTerminationDate,ProdOptCovTerminationDate,CoverageCostChangeDate,
		                          	PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
                                          	EstPCP1Patient,EstPCP2Patient,AssignmentDate,PayPeriodCostPre,
						PayPeriodCostPost,GoalAmount,MonthlyCostPre,MonthlyCostPost,
						MonthlyPremium,Volume,EmployerKey,Rate,RatePer,TaxFlag,BillingCode,
                                        	ReasonID,ReasonText,PriorCoverageMonth,DataChangeDate,AuditLogonID,
						Credits,OriginalVolume,VolumeAge,PaidThroughDate                                                                                                                                                                                                                                              
					From 	PersonCoverage 
					Where 	PersonsCoverageID = @PCID
				Insert into EventPersonsLevelCoverage
					Select 	PersonsCoverageID,EmployersID,PersonsID,OptionsLevelsID,LevelFlag,
						LevelAmount,EmployerKey,DataChangeDate,AuditLogonID 
 					From 	PersonsLevelCoverage 
					Where 	PersonsCoverageID = @PCID
				End
			--Select '1'
			Select @OptID_PC = OptionsID, @CovID_PC = eeCoverageLevelsID, @CovEndDt_PC = CoverageEndDate, 
				@CarTermDt_PC = CarrierTerminationDate, @ProdOptCovTermDt_PC = ProdOptCovTerminationDate 
			from PersonCoverage where PersonsCoverageID = @PCID AND CoverageEndDate IS NULL
			If @OptID_PC IS NOT NULL AND @OptID_PC > 0 -- update PC record for termination dates
				Begin
					If @OptID_PC <> @OptID_APC
						Begin
							Select @CarID_Old = CarriersID from Options Where OptionsID = @OptID_PC
							Select @CarID_New = CarriersID from Options Where OptionsID = @OptID_APC
							if @CarID_Old <> @CarID_New 
								Begin
									--When there is no change in term dates, do not update PC record
									If (Datediff(dd,@CarTermDt_PC,@Termdate) = 0 AND Datediff(dd,@ProdOptCovTermDt_PC,@Termdate) = 0 AND Datediff(dd,@CovEndDt_PC,@Termdate) = 0)
										select '@CarID_Old', @CarID_Old, '@CarID_New', @CarID_New 
									Else
										Begin
											Update PersonCoverage Set CarrierTerminationDate = @Termdate, ProdOptCovTerminationDate = @Termdate,
											CoverageEndDate = @Termdate  where PersonsCoverageID = @PCID
										End
								End
							Else
								Begin
									--When there is no change in term dates, do not update PC record
									If (Datediff(dd,@CarTermDt_PC,@Termdate) = 0 AND Datediff(dd,@ProdOptCovTermDt_PC,@Termdate) = 0)
										select '@CarID_Old', @CarID_Old, '@CarID_New', @CarID_New 
									Else
										Begin
											Update PersonCoverage Set ProdOptCovTerminationDate = @Termdate, CoverageEndDate = @Termdate  
											where PersonsCoverageID = @PCID
										End
								End
						End
					Else
						Begin
						if (@CovID_APC is not Null and @CovID_APC > 0) and (@CovID_PC is not null and @CovID_PC > 0 ) 
							Begin
							if @CovID_APC <> @CovID_PC
								Begin
									--When there is no change in term dates, do not update PC record
									If (Datediff(dd,@ProdOptCovTermDt_PC,@Termdate) = 0)
										select '@CovID_APC', @CovID_APC, '@CovID_PC', @CovID_PC 
									Else
										Begin
											Update PersonCoverage Set ProdOptCovTerminationDate = @Termdate where PersonsCoverageID = @PCID
										End
								End
							End
						End
				End -- end PC update

				Update 	PersonCoverage 
				Set 	ProductsID = apc.ProductsID,
					OptionsID = apc.OptionsID,    
					EmployersID = apc.EmployersID,
					eeCoverageLevelsID = apc.eeCoverageLevelsID,
					CoverageBeginDate = apc.CoverageBeginDate,
					CoverageChangeDate = apc.CoverageChangeDate,
					CoverageEndDate = apc.CoverageEndDate,
					TerminationAssignmentDate = apc.TerminationAssignmentDate,
					ProductStartDate = apc.ProductStartDate,
					CarrierStartDate = apc.CarrierStartDate,
					CarrierTerminationDate = apc.CarrierTerminationDate,
					ProdOptCovTerminationDate = apc.ProdOptCovTerminationDate,
					CoverageCostChangeDate = apc.CoverageCostChangeDate,
					PseudoSSN = apc.PseudoSSN,
					eeElectionTypeID = apc.eeElectionTypeID,
					eeEventID = apc.eeEventID,
					EventDate = apc.EventDate,
					PCPName1 = apc.PCPName1, 
			   		PCPName2 = apc.PCPName2, 
					EstPCP1Patient = apc.EstPCP1Patient,
					EstPCP2Patient = apc.EstPCP2Patient,
					Assignmentdate = apc.AssignmentDate,
					PayPeriodCostPre = apc.PayPeriodCostPre, 
					PayPeriodCostPost = apc.PayPeriodCostPost, 
					GoalAmount = apc.GoalAmount, 
					MonthlyCostPre = apc.MonthlyCostPre, 
					MonthlyCostPost = apc.MonthlyCostPost, 
					MonthlyPremium = apc.MonthlyPremium, 
					Volume = apc.Volume, 
					EmployerKey = apc.EmployerKey, 
					Rate = apc.Rate,
					RatePer = apc.RatePer,
					TaxFlag = apc.TaxFlag,
					BillingCode = apc.BillingCode,
					ReasonID = apc.ReasonID,
					ReasonText = apc.ReasonText,
					PriorCoverageMonth = apc.PriorCoverageMonth,
					AuditLogonID = apc.AuditLogonID,
					Credits = apc.Credits,
					OriginalVolume = apc.OriginalVolume,
					VolumeAge = apc.VolumeAge,
					PaidThroughDate = 
						Case	
							When apc.PaidThroughDate Is Null Then p.PaidThroughDate
							Else apc.PaidThroughDate
						End
				From 	AppPersonCoverage apc, PersonCoverage p
				Where 	p.PersonsCoverageID = @PCID
                            		and apc.AppPersonRecordID = @APRID
			end
		else     -- insert instead
			begin
		--		Select '2'
			Insert 	into 	PersonCoverage  
				(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, 
				CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate, ProductStartdate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate,  
				CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
				AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey, 
				Rate, Rateper, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,Credits,OriginalVolume,VolumeAge,PaidThroughDate)
			Select 	PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, 
				CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate, ProductStartdate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate,  
				CoverageCostChangeDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, 
				AssignmentDate, PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey, 
				Rate, Rateper, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, getdate(), AuditLogonID,Credits,OriginalVolume,VolumeAge,PaidThroughDate
			From 	AppPersonCoverage
			Where 	AppPersonRecordID = @APRID

			end    -- end if exists

		-- Delete the record from AppPersonCoverage table
        Delete From AppPersonCoverage Where AppPersonRecordID = @APRID

		-- Delete data from PersonsLevelCoverage for Product Type 11 (Multi Purpose Product)
		Delete From PersonsLevelCoverage where PersonsCoverageID = @PCID		

		If Exists(select * from AppPersonsLevelCoverage where AppPersonCoverageID = @APRID and PersonsCoverageID = @PCID)
			Update AppPersonsLevelCoverage 
			Set AppPersonCoverageID = 0
			where AppPersonCoverageID = @APRID 
				and PersonsCoverageID = @PCID
		
		-- Update process info in Pending table
		--TD3699
		--IF (select datediff(d,CoverageChangeDate,@CCD) from PendingPersCoverage Where AppPersonRecordID = @APRID) > 0
		if (select count(*) from PendingPersCoverage Where AppPersonRecordID = @APRID and CoverageChangeDate < @CCD) > 0

			Begin
				UPDATE PPC
				SET PPC.CoverageBeginDate = (Select Case
								When PPC1.CoverageBeginDate = PPC1.CoverageChangeDate Then @CCD
								Else PPC1.CoverageBeginDate
								End),
				PPC.CoverageChangeDate = @CCD,
				PPC.CoverageCostChangeDate = @CCD,
				PPC.ProcessFlag = 1,
				PPC.eeElectionTypeID = 17,
				PPC.AuditLogonID = @AuditLogonID
				FROM PendingPersCoverage PPC
				INNER JOIN PendingPersCoverage PPC1 ON PPC.PendingPersRecordID = PPC1.PendingPersRecordID
				WHERE PPC.AppPersonRecordID = @APRID 
	
			End
		Else
			Begin
				Update 	PendingPersCoverage
		              	Set 	AppPersonRecordID = 0, ProcessFlag = 1 , AuditLogonID = @AuditLogonID
				Where 	AppPersonRecordID = @APRID 
			End  
               
	    	-- Approve associated dependnets cov records
		If Exists(select * from AppDependentCoverage Where 	AppPersonRecordID = @APRID)
			Update 	AppDependentCoverage 
			Set 	eeApprovalFlagID = 1 , ApprovedBY = @ApprovedBy, ApprovalDate = @ApprovalDate
			Where 	AppPersonRecordID = @APRID 

		If Exists(select * from AppPersonsHSAContribution Where 	AppPersonRecordID = @APRID)
			Update 	AppPersonsHSAContribution 
			Set 	AppPersonRecordID = AppPersonRecordID
			Where 	AppPersonRecordID = @APRID 

		-- Reject any future approved coverages 'Rel 9.08
		If Exists(select * from AppPersonCoverage Where PersonsCoverageID = @PCID And AppPersonRecordID != @APRID And eeApprovalFlagID = 1 And CoverageChangeDate > @CCD)
			update AppPersonCoverage
			set eeApprovalFlagID = 4,
				RejectionReason = 'Rejected this (future eff.) coverage for a prior eff. coverage',
				AuditLogonID =  @AuditLogonID
			Where PersonsCoverageID = @PCID 
				And AppPersonRecordID != @APRID 
				And eeApprovalFlagID = 1
				And CoverageChangeDate > @CCD
		end
	END  -- end if requirements are met
else if (@AppFlag = 4)
	BEGIN
		DELETE	AppPersonsHSAContribution
		WHERE	AppPersonRecordID = @APRID

		exec stp_email_insert_request 3, @PersonsID, null, @APRID, null, null, null,  @AuditLogonID, @EmailRequestID output
		-- flush record
		--Select @MaxAppRejID = isnull(max(RejectedAppID),0) + 1 from RejectedAppPersonCoverage
		Exec stp_S_NewID 13,1,0,0,0,0,0,-5,@MaxAppRejID output
		
		
--		Select '2'		
		insert 	Into 	RejectedAppPersonCoverage
			(AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
			 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
			 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
			 EstPCP1Patient,EstPCP2Patient,AssignmentDate,GoalAmount,PayPeriodCostPre,PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,
			 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
			 ProofRequiredDate,Rate,RatePer,PendingFlag,SaveOrder,TaxFlag,BillingCode,ReasonID,ReasonText,PriorCoverageMonth,
			 DataChangeDate, AuditLogonID,FlexCreditRecordID,ExcessCreditRecordID,Credits,OriginalVolume,RejectedAppID)
		select 	AppPersonRecordID,PersonsCoverageID,PersonsID,ProductsID,OptionsID,EmployersID,eeCoverageLevelsID,CoverageBeginDate,
			 CoverageChangeDate,CoverageEndDate,TerminationAssignmentDate,ProductStartDate,CarrierStartDate,CarrierTerminationDate,
			 ProdOptCovTerminationDate,CoverageCostChangeDate,PseudoSSN,eeElectionTypeID,eeEventID,EventDate,PCPName1,PCPName2,
			 EstPCP1Patient,EstPCP2Patient,AssignmentDate,GoalAmount,PayPeriodCostPre,PayPeriodCostPost,MonthlyCostPre,MonthlyCostPost,
			 MonthlyPremium,Volume,EmployerKey,eeApprovalFlagID,ApprovedBy,ApprovalDate,RejectionReason,ProofDocument,ProofSubmissionDate,
			 ProofRequiredDate,Rate,RatePer,PendingFlag,SaveOrder,TaxFlag,BillingCode,ReasonID,ReasonText,PriorCoverageMonth,
			 DataChangeDate, AuditLogonID,FlexCreditRecordID,ExcessCreditRecordID,Credits,OriginalVolume, @MaxAppRejID 
		from 	AppPersonCoverage 
		where 	AppPersonRecordID = @APRID
		
		If Exists (Select * from AppPersonsLevelCoverage Where AppPersonCoverageID = @APRID) -- For PType 11, remove App Level Records
			Begin
			INSERT 	INTO 	RejectedPersonsLevelCoverage 
				(PersonsLevelCoverageID, PersonsCoverageID, CoverageRecordID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, 
				LevelAmount, RejectedTableID, CYNYFlag, EmployerKey, AuditLogonID)
			SELECT 	PersonsLevelsCoverageID, PersonsCoverageID, AppPersonCoverageID, EmployersID, PersonsID, OptionsLevelsID, LevelFlag, 
				LevelAmount, 0, 0, EmployerKey, AuditLogonID 
			FROM 	AppPersonsLevelCoverage 
			WHERE 	AppPersonCoverageID = @APRID

			DELETE FROM AppPersonsLevelCoverage WHERE AppPersonCoverageID = @APRID
			End
				 
		Delete From AppPersonCoverage Where AppPersonRecordID = @APRID
		-- if there is a corresponding record in pending, reject that also  (7/25/01)
		Update PendingPersCoverage Set eeApprovalFlagID = 4, RejectionReason = @RejectionReason, AuditLogonID = @AuditLogonID where AppPersonRecordID = @APRID 
   		-- if there are corresponding dependent coverages, reject those (8/1/01)
		Update AppDependentCoverage Set eeApprovalFlagID = 4, RejectionReason = @RejectionReason, AuditLogonID = @AuditLogonID where AppPersonRecordID = @APRID 
		-- Delete BeneficiaryCoveragePercents if no other coverages are associated
		exec Stp_BeneficiaryCoveragePercents_Cleanup @PersonsID,  @ProductsID, @Employersid
	END
else if (@AppFlag = 1)
	BEGIN
		-- Update process info in Pending table
		if exists( select * from pendingPersCoverage where AppPersonRecordID = @APRID and ProcessFlag <> 1 )
			begin
				UPDATE PPC
				SET PPC.CoverageBeginDate = (Select Case
								When PPC1.CoverageBeginDate = PPC1.CoverageChangeDate Then @CCD
								Else PPC1.CoverageBeginDate
								End),
				PPC.CoverageChangeDate = @CCD,
				PPC.CoverageCostChangeDate = @CCD,
				PPC.ProcessFlag = 1,
				PPC.eeElectionTypeID = 17,
				PPC.AuditLogonID = @AuditLogonID
				FROM PendingPersCoverage PPC
				INNER JOIN PendingPersCoverage PPC1 ON PPC.PendingPersRecordID = PPC1.PendingPersRecordID
				WHERE PPC.AppPersonRecordID = @APRID 
			end

		If Exists(select * from AppDependentCoverage Where 	AppPersonRecordID = @APRID)
		begin
			-- Approve associated dependnets cov records
			Update 	AppDependentCoverage 
			Set 	eeApprovalFlagID = 1 , ApprovedBY = @ApprovedBy, ApprovalDate = @ApprovalDate
			Where 	AppPersonRecordID = @APRID 
		end

		-- Reject any future approved coverages 'Rel 9.08
		If Exists(select * from AppPersonCoverage Where PersonsCoverageID = @PCID And AppPersonRecordID != @APRID And eeApprovalFlagID = 1 And CoverageChangeDate > @CCD) 
		begin
				update AppPersonCoverage
				set eeApprovalFlagID = 4,
					RejectionReason = 'Rejected this (future eff.) coverage for a prior eff. coverage',
					AuditLogonID =  @AuditLogonID
				Where PersonsCoverageID = @PCID 
					And AppPersonRecordID != @APRID 
					And eeApprovalFlagID = 1
					And CoverageChangeDate > @CCD
		end	
--			Select '3'
	END

-- if CED not null and CED < CCD, set CED = CCD    8/2/2001, 
if (@CED is not null) and (@CED < @CCD) 
	BEGIN
		Update AppPersonCoverage Set CoverageEndDate = @CCD Where AppPersonRecordID = @APRID
		Update AppDependentCoverage Set CoverageEndDate = @CCD Where AppPersonRecordID = @APRID
		set @CED = @CCD							
	END
--select '@CED', @CED, '@CED_deleted', @CED_deleted, '@PCID', @PCID, '@eeProductTypeID', @eeProductTypeID, '@optoutflag', @optoutflag,'dt', getdate(), '@APRID', @APRID

-- reset persons HSA contribution QC# 10526
If ((@CED is not null) AND (@CED != isnull(@CED_deleted,'')) AND @eeProductTypeID = 14 and @optoutflag = 0)
	BEGIN
		if datediff(day, @CCD, @CED) = 0 -- coverage not effective 
			set @CED = dateadd(day, -1, @CED) 

		Exec stp_P_ResetPersonsHSAContribution @PersonsID, @EmployersID, @ProductsID, @CED, 0, 1, @AuditLogonID, @APRID
	END


--EMAILS
if (@AppFlag_old = 2) and (@AppFlag = 1)
	BEGIN	--approved email
		-- TD 4790
		
		Select 	@PersonsID = PersonsID,@APRID = AppPersonRecordID,@AuditLogonID = AuditLogonID,
				@CCD = CoverageChangeDate,@CoverageCostChangeDate = CoverageCostChangeDate,
				@CED = CoverageEndDate,@PCID = PersonsCoverageID from inserted
				
		If @CED is NULL
			Begin
				If @CCD <= @curdate and @CoverageCostChangeDate <= @curdate	
					begin
						exec stp_email_insert_request 4, @PersonsID, @PCID, null, null, null, null , @AuditLogonID , @EmailRequestID output
					end
				Else
					begin
						exec stp_email_insert_request 4, @PersonsID, null, @APRID, null, null, null , @AuditLogonID , @EmailRequestID output
					end
			End
	END
	
END

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

