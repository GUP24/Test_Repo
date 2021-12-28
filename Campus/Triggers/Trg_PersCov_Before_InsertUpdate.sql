if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_PersCov_Before_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_PersCov_Before_InsertUpdate]
GO
SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_PersCov_Before_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_PersCov_Before_Insert]
GO

CREATE TRIGGER Trg_PersCov_Before_Insert ON PersonCoverage 
INSTEAD OF INSERT 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		Checking Coverage End Date
CAMPUS VERSION: 5.0
DATE CREATED:	[02/04/2003]
AUTHOR: 	[sdarisipudi]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________________________
8/13/2003	sdarisipudi	Updated for the new column TerminationAssignmentDate
8/19/2003	yogesh		updated for TerminationAssignmentDate logic
12/4/2003	yogesh		updated for date format
1/30/2004	subhash		#5514 CoverageCostChangeDate is same as CoverageChangeDate or later (can not be before)
2/11/2004	yogesh		Added the Credits field to the INsert and UPdate statement
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
3/18/2004	yogesh		added FAST_FORWARD to the cursor
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		separated [trg_PersCov_Before_InsertUpdate] into [Trg_PersCov_Before_Insert] and [Trg_PersCov_Before_Update]
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
--------------------------------------------------------------------------------------------------------------------------------------------*/

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		declare @CCD smalldatetime, @CED smalldatetime, @PCID int, @TerminationAssignmentDate smalldatetime, @CovCostCngDt smalldatetime

		Declare cPersCov Cursor FAST_FORWARD for
			select PersonsCoverageID, CoverageChangeDate, CoverageEndDate,TerminationAssignmentDate, CoverageCostChangeDate from Inserted
		Open cPersCov
		Fetch next from cPersCov into @PCID, @CCD, @CED,@TerminationAssignmentDate, @CovCostCngDt

		While (@@Fetch_Status = 0)
			begin			
				-- If coverage is terminated, and CED < CCD, then CED = CCD
				if (@CED is not null) and (@CED < @CCD)
					set @CED = @CCD

				if @CED is NOT NULL  and @TerminationAssignmentDate is NULL
					Set @TerminationAssignmentDate = convert(smalldatetime,getdate(),101)
				
				if @CED is NULL and @TerminationAssignmentDate is NOT NULL
					set @TerminationAssignmentDate = NULL
					
				if ( (convert(smalldatetime,@CovCostCngDt,101) < convert(smalldatetime,@CCD,101)) OR (@CovCostCngDt IS NULL) )
					Set @CovCostCngDt = @CCD

				Set @CovCostCngDt = convert(varchar, @CovCostCngDt,101)

				IF NOT EXISTS (SELECT * FROM PersonCoverage Where PersonsCoverageID = @PCID)
					begin -- insert record
						Insert 	into 	PersonCoverage  
							(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
							CoverageEndDate, TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate,CoverageCostChangeDate, 
							PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
							PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
							Rate, RatePer, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,Credits,OriginalVolume,VolumeAge,
							PaidThroughDate, ChangeComment)
						Select 	PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
							@CED, @TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, @CovCostCngDt, 
							PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
							PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
							Rate, RatePer, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, getdate(), AuditLogonID,Credits,OriginalVolume,VolumeAge,
							PaidThroughDate, ChangeComment
						From 	inserted 
						Where	PersonsCoverageID = @PCID
					end
				ELSE
					begin -- update record
						Update 	PersonCoverage 
						set	PersonsCoverageID = I.PersonsCoverageID, PersonsID = I.PersonsID, ProductsID = I.ProductsID, OptionsID = I.OptionsID, EmployersID = I.EmployersID, 
							eeCoverageLevelsID = I.eeCoverageLevelsID, CoverageBeginDate = I.CoverageBeginDate, CoverageChangeDate = I.CoverageChangeDate, 
							CoverageEndDate = @CED, TerminationAssignmentDate = @TerminationAssignmentDate, ProductStartDate = I.ProductStartDate, CarrierStartDate = I.CarrierStartDate, 
							CarrierTerminationDate = I.CarrierTerminationDate, ProdOptCovTerminationDate = I.ProdOptCovTerminationDate, CoverageCostChangeDate = @CovCostCngDt, 
							PseudoSSN = I.PseudoSSN, eeElectionTypeID = I.eeElectionTypeID, eeEventID = I.eeEventID, EventDate = I.EventDate, 
							PCPName1 = I.PCPName1, PCPName2 = I.PCPName2, EstPCP1Patient = I.EstPCP1Patient, EstPCP2Patient = I.EstPCP2Patient, AssignmentDate = I.AssignmentDate,
							PayPeriodCostPre = I.PayPeriodCostPre, PayPeriodCostPost = I.PayPeriodCostPost, GoalAmount = I.GoalAmount, MonthlyCostPre = I.MonthlyCostPre, 
							MonthlyCostPost = I.MonthlyCostPost, MonthlyPremium = I.MonthlyPremium, Volume = I.Volume, EmployerKey = I.EmployerKey, Rate = I.Rate, 
							RatePer = I.RatePer, TaxFlag = I.TaxFlag, BillingCode = I.BillingCode, ReasonID = I.ReasonID, ReasonText = I.ReasonText, 
							PriorCoverageMonth = I.PriorCoverageMonth, DataChangeDate = getdate(), AuditLogonID = I.AuditLogonID,Credits = I.Credits,
							OriginalVolume = I.OriginalVolume,VolumeAge = I.VolumeAge,PaidThroughDate = I.PaidThroughDate, ChangeComment = I.ChangeComment
						From 	PersonCoverage PC, inserted I
						Where 	PC.PersonsCoverageID = I.PersonsCoverageID AND I.PersonsCoverageID = @PCID
					end

				Fetch next from cPersCov into @PCID, @CCD, @CED,@TerminationAssignmentDate, @CovCostCngDt
			end

		deallocate cPersCov
	END
ELSE
	-- Trigger Bypass
	BEGIN
		Insert into PersonCoverage  
			(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
			CoverageEndDate, TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate,CoverageCostChangeDate, 
			PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
			PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
			Rate, RatePer, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,Credits,OriginalVolume,VolumeAge,
			PaidThroughDate, ChangeComment)
		Select PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
			CoverageEndDate, TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate,CoverageCostChangeDate, 
			PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
			PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
			Rate, RatePer, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,Credits,OriginalVolume,VolumeAge,
			PaidThroughDate, ChangeComment
		From Inserted
	END

GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_PersCov_Before_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_PersCov_Before_Update]
GO

CREATE TRIGGER Trg_PersCov_Before_Update ON PersonCoverage 
INSTEAD OF UPDATE 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		Checking Coverage End Date
CAMPUS VERSION: 5.0
DATE CREATED:	[02/04/2003]
AUTHOR: 	[sdarisipudi]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________________________
8/13/2003	sdarisipudi	Updated for the new column TerminationAssignmentDate
8/19/2003	yogesh		updated for TerminationAssignmentDate logic
12/4/2003	yogesh		updated for date format
1/30/2004	subhash		#5514 CoverageCostChangeDate is same as CoverageChangeDate or later (can not be before)
2/11/2004	yogesh		Added the Credits field to the INsert and UPdate statement
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
3/18/2004	yogesh		added FAST_FORWARD to the cursor
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		separated [trg_PersCov_Before_InsertUpdate] into [Trg_PersCov_Before_Insert] and [Trg_PersCov_Before_Update]
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
1/29/2010	Subhash		QC#10526: Validate HD coverage termination for HSA coverage termination
--------------------------------------------------------------------------------------------------------------------------------------------*/

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		declare @CCD smalldatetime, @CED smalldatetime, @PCID int, @TerminationAssignmentDate smalldatetime, @CovCostCngDt smalldatetime,
				@ProductsID int, @OptionsID int, @UpdateFlag tinyint, @PersonsID int

		Declare cPersCov Cursor FAST_FORWARD for
			select PersonsCoverageID, CoverageChangeDate, CoverageEndDate,TerminationAssignmentDate, CoverageCostChangeDate,
					ProductsID, OptionsID, PersonsID , 1
			from Inserted
		Open cPersCov
		Fetch next from cPersCov into @PCID, @CCD, @CED,@TerminationAssignmentDate, @CovCostCngDt, @ProductsID, @OptionsID, @PersonsID, @UpdateFlag

		While (@@Fetch_Status = 0)
			begin	
			
			-- If coverage is terminated, and CED < CCD, then CED = CCD
			if (@CED is not null) and (@CED < @CCD)
				set @CED = @CCD

			if ((@CED is NOT NULL) And Exists( select * from DependencyProducts dp
													inner join products pr on dp.PrimaryProductID = pr.ProductsID
													inner join products pr2 on dp.DependencyProductID = pr2.ProductsID
													inner join options o2 on dp.DependencyOptionsID = o2.OptionsID
													inner join personcoverage pc on pc.productsID = dp.DependencyProductID and pc.OptionsID = dp.DependencyOptionsID
												where dp.PrimaryProductID = @ProductsID
													and dp.PrimaryOptionsID = @OptionsID
													and pr.eeProductTypeID = 14
													and o2.HighDeductibleFlag = 1
													and pc.PersonsID = @PersonsID
													and pc.CoverageEndDate is null)) -- HD coverage is active, keep HSA active

					set @UpdateFlag = 0
			
			if @UpdateFlag = 1
			begin
				if @CED is NOT NULL  and @TerminationAssignmentDate is NULL
					Set @TerminationAssignmentDate = convert(smalldatetime,getdate(),101)
				
				if @CED is NULL and @TerminationAssignmentDate is NOT NULL
					set @TerminationAssignmentDate = NULL
					
				if ( (convert(smalldatetime,@CovCostCngDt,101) < convert(smalldatetime,@CCD,101)) OR (@CovCostCngDt IS NULL) )
					Set @CovCostCngDt = @CCD

				Set @CovCostCngDt = convert(varchar, @CovCostCngDt,101)

				IF NOT EXISTS (SELECT * FROM PersonCoverage Where PersonsCoverageID = @PCID)
					begin -- insert record
					Insert 	into 	PersonCoverage  
									(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
									CoverageEndDate, TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate,CoverageCostChangeDate, 
									PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
									PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
									Rate, RatePer, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,Credits,OriginalVolume,VolumeAge,
									PaidThroughDate, ChangeComment)
						Select 	PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
							@CED, @TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, @CovCostCngDt, 
							PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
							PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
							Rate, RatePer, TaxFlag, BillingCode, ReasonID, ReasonText, PriorCoverageMonth, getdate(), AuditLogonID,Credits,OriginalVolume,VolumeAge,
							PaidThroughDate, ChangeComment
						From 	inserted 
						Where	PersonsCoverageID = @PCID
					end
				ELSE
					begin -- update record
						Update 	PersonCoverage 
						--set	PersonsCoverageID = I.PersonsCoverageID, 
						set	PersonsID = I.PersonsID, ProductsID = I.ProductsID, OptionsID = I.OptionsID, EmployersID = I.EmployersID, 
							eeCoverageLevelsID = I.eeCoverageLevelsID, CoverageBeginDate = I.CoverageBeginDate, CoverageChangeDate = I.CoverageChangeDate, 
							CoverageEndDate = @CED, TerminationAssignmentDate = @TerminationAssignmentDate, ProductStartDate = I.ProductStartDate, CarrierStartDate = I.CarrierStartDate, 
							CarrierTerminationDate = I.CarrierTerminationDate, ProdOptCovTerminationDate = I.ProdOptCovTerminationDate, CoverageCostChangeDate = @CovCostCngDt, 
							PseudoSSN = I.PseudoSSN, eeElectionTypeID = I.eeElectionTypeID, eeEventID = I.eeEventID, EventDate = I.EventDate, 
							PCPName1 = I.PCPName1, PCPName2 = I.PCPName2, EstPCP1Patient = I.EstPCP1Patient, EstPCP2Patient = I.EstPCP2Patient, AssignmentDate = I.AssignmentDate,
							PayPeriodCostPre = I.PayPeriodCostPre, PayPeriodCostPost = I.PayPeriodCostPost, GoalAmount = I.GoalAmount, MonthlyCostPre = I.MonthlyCostPre, 
							MonthlyCostPost = I.MonthlyCostPost, MonthlyPremium = I.MonthlyPremium, Volume = I.Volume, EmployerKey = I.EmployerKey, Rate = I.Rate, 
							RatePer = I.RatePer, TaxFlag = I.TaxFlag, BillingCode = I.BillingCode, ReasonID = I.ReasonID, ReasonText = I.ReasonText, 
							PriorCoverageMonth = I.PriorCoverageMonth, DataChangeDate = getdate(), AuditLogonID = I.AuditLogonID,Credits = I.Credits,
							OriginalVolume = I.OriginalVolume,VolumeAge = I.VolumeAge,PaidThroughDate = I.PaidThroughDate, ChangeComment = I.ChangeComment
						From 	PersonCoverage PC, inserted I
						Where 	PC.PersonsCoverageID = I.PersonsCoverageID AND I.PersonsCoverageID = @PCID
					end
			end -- UpdateFlag = 1
			
			Fetch next from cPersCov into @PCID, @CCD, @CED,@TerminationAssignmentDate, @CovCostCngDt, @ProductsID, @OptionsID, @PersonsID, @UpdateFlag
			end

		deallocate cPersCov

	END
ELSE
	-- Trigger Bypass
	BEGIN
		Update 	pc 
		--Set	PersonsCoverageID			= I.PersonsCoverageID,
		Set	PersonsID					= I.PersonsID, 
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
			PayPeriodCostPre			= I.PayPeriodCostPre, 
			PayPeriodCostPost			= I.PayPeriodCostPost, 
			GoalAmount					= I.GoalAmount, 
			MonthlyCostPre				= I.MonthlyCostPre, 
			MonthlyCostPost				= I.MonthlyCostPost, 
			MonthlyPremium				= I.MonthlyPremium, 
			Volume						= I.Volume, 
			EmployerKey					= I.EmployerKey, 
			Rate						= I.Rate, 
			RatePer						= I.RatePer, 
			TaxFlag						= I.TaxFlag, 
			BillingCode					= I.BillingCode, 
			ReasonID					= I.ReasonID, 
			ReasonText					= I.ReasonText, 
			PriorCoverageMonth			= I.PriorCoverageMonth, 
			DataChangeDate				= I.DataChangeDate, 
			AuditLogonID				= I.AuditLogonID,
			Credits						= I.Credits,
			OriginalVolume				= I.OriginalVolume,
			VolumeAge					= I.VolumeAge,
			PaidThroughDate				= I.PaidThroughDate, 
			ChangeComment				= I.ChangeComment
		From	PersonCoverage pc
		Inner Join Inserted I
			On	pc.PersonsCoverageID = I.PersonsCoverageID
	END

GO

