if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NYPersCov_Before_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NYPersCov_Before_InsertUpdate]
GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NYPersCov_Before_Insert]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NYPersCov_Before_Insert]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_NYPersCov_Before_Insert ON dbo.NextYearPersonCoverage 
INSTEAD OF INSERT
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		TerminationAssignmentDate
CAMPUS VERSION: 5.0 PATCH C
DATE CREATED:	[08/20/2003]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
12/4/2003	Yogesh			converted date format
___________________________________________________________________________________________________________________
1/30/2004	subhash		#5514 CoverageCostChangeDate is same as CoverageChangeDate or later (can not be before)
2/11/2004	yogesh			added flex changes to the trigger
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
3/18/2004	yogesh		added FAST_FORWARD to the cursor
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		separated [trg_NYPersCov_Before_InsertUpdate] into [Trg_NYPersCov_Before_Insert] and [Trg_NYPersCov_Before_Update]
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		declare  @CED smalldatetime, @PCID int, @TerminationAssignmentDate smalldatetime, @CCD smalldatetime, @CovCostCngDt smalldatetime

		Declare cPersCov Cursor FAST_FORWARD for
			select PersonsCoverageID, CoverageEndDate,TerminationAssignmentDate, CoverageChangeDate, CoverageCostChangeDate from Inserted
		Open cPersCov
		Fetch next from cPersCov into @PCID,  @CED,@TerminationAssignmentDate, @CCD, @CovCostCngDt

		While (@@Fetch_Status = 0)
			begin

			if @CED is NOT NULL  and @TerminationAssignmentDate is NULL
				Set @TerminationAssignmentDate = convert(smalldatetime,getdate(),101)
			
			if @CED is NULL and @TerminationAssignmentDate is NOT NULL
				set @TerminationAssignmentDate = NULL

			if ( (convert(smalldatetime,@CovCostCngDt,101) < convert(smalldatetime,@CCD,101)) OR (@CovCostCngDt IS NULL) )
				Set @CovCostCngDt = @CCD

			Set @CovCostCngDt = convert(varchar, @CovCostCngDt,101)		

			if (@CED IS NOT NULL and @CED < @CCD)
				Set @CED = convert(varchar, @CCD, 101)
			
			IF NOT EXISTS (SELECT * FROM NextYearPersonCoverage Where PersonsCoverageID = @PCID)
				begin -- insert record
				Insert 	into 	NextYearPersonCoverage  
				(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
				CoverageEndDate,TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, 
				PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
				PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
				Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,Credits,OriginalVolume,VolumeAge)
				Select 	PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
					@CED, @TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, @CovCostCngDt, 
					PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
					PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
					Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, getdate(), AuditLogonID,Credits,OriginalVolume,VolumeAge
					From 	inserted 
					Where	PersonsCoverageID = @PCID
				end
			ELSE
				begin -- update record
				Update 	NextYearPersonCoverage 
				set	PersonsCoverageID = I.PersonsCoverageID, PersonsID = I.PersonsID, ProductsID = I.ProductsID, OptionsID = I.OptionsID, EmployersID = I.EmployersID, 
					eeCoverageLevelsID = I.eeCoverageLevelsID, CoverageBeginDate = I.CoverageBeginDate, CoverageChangeDate = I.CoverageChangeDate, 
					CoverageEndDate = @CED, TerminationAssignmentDate = @TerminationAssignmentDate, ProductStartDate = I.ProductStartDate, CarrierStartDate = I.CarrierStartDate, 
					CarrierTerminationDate = I.CarrierTerminationDate, ProdOptCovTerminationDate = I.ProdOptCovTerminationDate, CoverageCostChangeDate = @CovCostCngDt, 
					PseudoSSN = I.PseudoSSN, eeElectionTypeID = I.eeElectionTypeID, eeEventID = I.eeEventID, EventDate = I.EventDate, 
					PCPName1 = I.PCPName1, PCPName2 = I.PCPName2, EstPCP1Patient = I.EstPCP1Patient, EstPCP2Patient = I.EstPCP2Patient, AssignmentDate = I.AssignmentDate,
					PayPeriodCostPre = I.PayPeriodCostPre, PayPeriodCostPost = I.PayPeriodCostPost, GoalAmount = I.GoalAmount, MonthlyCostPre = I.MonthlyCostPre, 
					MonthlyCostPost = I.MonthlyCostPost, MonthlyPremium = I.MonthlyPremium, Volume = I.Volume, EmployerKey = I.EmployerKey, Rate = I.Rate, 
					RatePer = I.RatePer, TaxFlag = I.TaxFlag, BillingCode = I.BillingCode, ConfirmationFlag = I.ConfirmationFlag, ConfirmationDateTime = I.ConfirmationDateTime,
					ReasonID = I.ReasonID, ReasonText = I.ReasonText, PriorCoverageMonth = I.PriorCoverageMonth, DataChangeDate = getdate(), AuditLogonID = I.AuditLogonID,
					Credits = I.Credits,OriginalVolume = I.OriginalVolume,VolumeAge = i.VolumeAge
				From 	NextYearPersonCoverage PC, inserted I
				Where 	PC.PersonsCoverageID = I.PersonsCoverageID AND I.PersonsCoverageID = @PCID
				end

			Fetch next from cPersCov into @PCID,  @CED,@TerminationAssignmentDate, @CCD, @CovCostCngDt
			end

		deallocate cPersCov

	END
ELSE
	-- Trigger Bypass
	BEGIN
		Insert into NextYearPersonCoverage  
			(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
			CoverageEndDate,TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, 
			PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
			PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
			Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, 
			DataChangeDate, AuditLogonID,Credits,OriginalVolume,VolumeAge)
		Select PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
			CoverageEndDate,TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, 
			PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
			PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
			Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, 
			DataChangeDate, AuditLogonID,Credits,OriginalVolume,VolumeAge
		From Inserted
	END


GO


if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_NYPersCov_Before_Update]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_NYPersCov_Before_Update]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

CREATE TRIGGER Trg_NYPersCov_Before_Update ON dbo.NextYearPersonCoverage 
INSTEAD OF UPDATE 
AS

/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		TerminationAssignmentDate
CAMPUS VERSION: 5.0 PATCH C
DATE CREATED:	[08/20/2003]
AUTHOR: 	[yogesh]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
12/4/2003	Yogesh			converted date format
___________________________________________________________________________________________________________________
1/30/2004	subhash		#5514 CoverageCostChangeDate is same as CoverageChangeDate or later (can not be before)
2/11/2004	yogesh			added flex changes to the trigger
2/25/2004	yogesh		added field list to the insert statement and a new field "OriginalVolume" to INSERT\UPDATE
3/18/2004	yogesh		added FAST_FORWARD to the cursor
02/27/2008	BViall		Added Trigger Bypass code (TD #8439)
07/07/2008	BViall		separated [trg_NYPersCov_Before_InsertUpdate] into [Trg_NYPersCov_Before_Insert] and [Trg_NYPersCov_Before_Update]
07/07/2008	BViall		added ELSE to trigger bypass code to accommodate INSTEAD OF behavior
1/29/2010	Subhash		QC#10526: Validate HD coverage termination for HSA coverage termination
--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
	BEGIN
		declare  @CED smalldatetime, @PCID int, @TerminationAssignmentDate smalldatetime, @CCD smalldatetime, @CovCostCngDt smalldatetime,
				@ProductsID int, @OptionsID int, @UpdateFlag tinyint, @PersonsID int


		Declare cPersCov Cursor FAST_FORWARD for
			select PersonsCoverageID, CoverageEndDate,TerminationAssignmentDate, CoverageChangeDate, CoverageCostChangeDate,
					ProductsID, OptionsID, PersonsID, 1  from Inserted
		Open cPersCov
		Fetch next from cPersCov into @PCID,  @CED,@TerminationAssignmentDate, @CCD, @CovCostCngDt, @ProductsID, @OptionsID, @PersonsID, @UpdateFlag

		While (@@Fetch_Status = 0)
			begin

			if (@CED IS NOT NULL and @CED < @CCD)
				Set @CED = convert(varchar, @CCD, 101)

			if ((@CED is NOT NULL) And Exists( select * from NextYearDependencyProducts dp
													inner join NextYearproducts pr on dp.PrimaryProductID = pr.ProductsID
													inner join NextYearproducts pr2 on dp.DependencyProductID = pr2.ProductsID
													inner join NextYearoptions o2 on dp.DependencyOptionsID = o2.OptionsID
													inner join NextYearpersoncoverage pc on pc.productsID = dp.DependencyProductID and pc.OptionsID = dp.DependencyOptionsID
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
				
				IF NOT EXISTS (SELECT * FROM NextYearPersonCoverage Where PersonsCoverageID = @PCID)
					begin -- insert record
					Insert 	into 	NextYearPersonCoverage  
					(PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
					CoverageEndDate,TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, CoverageCostChangeDate, 
					PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
					PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
					Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, DataChangeDate, AuditLogonID,Credits,OriginalVolume,VolumeAge)
					Select 	PersonsCoverageID, PersonsID, ProductsID, OptionsID, EmployersID, eeCoverageLevelsID, CoverageBeginDate, CoverageChangeDate, 
						@CED, @TerminationAssignmentDate, ProductStartDate, CarrierStartDate, CarrierTerminationDate, ProdOptCovTerminationDate, @CovCostCngDt, 
						PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, EstPCP1Patient, EstPCP2Patient, AssignmentDate,
						PayPeriodCostPre, PayPeriodCostPost, GoalAmount, MonthlyCostPre, MonthlyCostPost, MonthlyPremium, Volume, EmployerKey,
						Rate, RatePer, TaxFlag, BillingCode, ConfirmationFlag, ConfirmationDateTime, ReasonID, ReasonText, PriorCoverageMonth, getdate(), AuditLogonID,Credits,OriginalVolume,VolumeAge
						From 	inserted 
						Where	PersonsCoverageID = @PCID
					end
				ELSE
					begin -- update record
					Update 	NextYearPersonCoverage 
					set	PersonsCoverageID = I.PersonsCoverageID, PersonsID = I.PersonsID, ProductsID = I.ProductsID, OptionsID = I.OptionsID, EmployersID = I.EmployersID, 
						eeCoverageLevelsID = I.eeCoverageLevelsID, CoverageBeginDate = I.CoverageBeginDate, CoverageChangeDate = I.CoverageChangeDate, 
						CoverageEndDate = @CED, TerminationAssignmentDate = @TerminationAssignmentDate, ProductStartDate = I.ProductStartDate, CarrierStartDate = I.CarrierStartDate, 
						CarrierTerminationDate = I.CarrierTerminationDate, ProdOptCovTerminationDate = I.ProdOptCovTerminationDate, CoverageCostChangeDate = @CovCostCngDt, 
						PseudoSSN = I.PseudoSSN, eeElectionTypeID = I.eeElectionTypeID, eeEventID = I.eeEventID, EventDate = I.EventDate, 
						PCPName1 = I.PCPName1, PCPName2 = I.PCPName2, EstPCP1Patient = I.EstPCP1Patient, EstPCP2Patient = I.EstPCP2Patient, AssignmentDate = I.AssignmentDate,
						PayPeriodCostPre = I.PayPeriodCostPre, PayPeriodCostPost = I.PayPeriodCostPost, GoalAmount = I.GoalAmount, MonthlyCostPre = I.MonthlyCostPre, 
						MonthlyCostPost = I.MonthlyCostPost, MonthlyPremium = I.MonthlyPremium, Volume = I.Volume, EmployerKey = I.EmployerKey, Rate = I.Rate, 
						RatePer = I.RatePer, TaxFlag = I.TaxFlag, BillingCode = I.BillingCode, ConfirmationFlag = I.ConfirmationFlag, ConfirmationDateTime = I.ConfirmationDateTime,
						ReasonID = I.ReasonID, ReasonText = I.ReasonText, PriorCoverageMonth = I.PriorCoverageMonth, DataChangeDate = getdate(), AuditLogonID = I.AuditLogonID,
						Credits = I.Credits,OriginalVolume = I.OriginalVolume,VolumeAge = i.VolumeAge
					From 	NextYearPersonCoverage PC, inserted I
					Where 	PC.PersonsCoverageID = I.PersonsCoverageID AND I.PersonsCoverageID = @PCID
					end
				end-- UpdateFlag = 1

			Fetch next from cPersCov into @PCID,  @CED,@TerminationAssignmentDate, @CCD, @CovCostCngDt, @ProductsID, @OptionsID, @PersonsID, @UpdateFlag
			end

		deallocate cPersCov

	END
ELSE
	-- Trigger Bypass
	BEGIN
		Update 	nypc 
		Set	PersonsCoverageID			= I.PersonsCoverageID, 
			PersonsID					= I.PersonsID, 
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
			ConfirmationFlag			= I.ConfirmationFlag, 
			ConfirmationDateTime		= I.ConfirmationDateTime,
			ReasonID					= I.ReasonID, 
			ReasonText					= I.ReasonText, 
			PriorCoverageMonth			= I.PriorCoverageMonth, 
			DataChangeDate				= I.DataChangeDate, 
			AuditLogonID				= I.AuditLogonID,
			Credits						= I.Credits,
			OriginalVolume				= I.OriginalVolume,
			VolumeAge					= I.VolumeAge
		From 	NextYearPersonCoverage nypc
		Inner Join Inserted I
			On 	nypc.PersonsCoverageID = I.PersonsCoverageID
	END


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

