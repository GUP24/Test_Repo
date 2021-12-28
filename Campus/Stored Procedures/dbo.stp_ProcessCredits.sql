SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_ProcessCredits]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_ProcessCredits]
GO

Create Procedure dbo.stp_ProcessCredits
	@CoverageID int = Null,
	@CallID tinyint = 0,
	@NYFlag tinyint = 0,
	@ReturnValue int Output
as

/**
	*********COMMENT INFORMATION*******
	Creation Date 	: 1/19/2004
	Created By		: yogesh
	Description		: This procedure wraps the  flex  credit processing for a particular benefit record.
					CallID = 0 -- Reg Process
							1 -- App Record changes process
							3 -- Pers Cov process
							5 -- Pending pers cov process
	Modification Date	:
	Modified By		:
	Description		:
	
	CallID :
		0 -- Earn Credits (App)
		1 -- Earn Credit (Pers)
		2 -- Excess Credits
		3 -- Flex Eligibility		
	NYFlag = 0 -- CY, 1 -- NY
**/


/** Test Variable Definition
Declare @CoverageID int ,
	@CallID tinyint ,
	@NYFlag tinyint ,
	@ReturnValue int 

Set 	@CoverageID = 74613
set	@CallID  = 0
set	@NYFlag  = 0
End Test Variable Definition **/

Declare @RetVal int, @Status tinyint

Declare @FlexCreditUsageFlag tinyint , @FlexCreditUpdateFlag tinyint, @ExcessCreditsFlag tinyint

Declare @EarnCreditsFlag tinyint, @AllocateCreditsFlag tinyint,
	@PersonsID int ,@ProductsID int ,@EmployersID int ,@EffDate smalldatetime ,@eeEventsID int,
	@Credits decimal(18,4),@AppRecID int, @CoverageEndDate smalldatetime,@ApprovalFlag tinyint,
	@EventDefinitionFlag tinyint

Set @Status = 0
Set @EventDefinitionFlag = 0

BEGIN
SET NOCOUNT ON

	If @ReturnValue > 0
		Set @RetVal = @ReturnValue
		
	Set @ReturnValue = 0

	if @CallID in (0,1)
		BEGIN
			Select @EmployersID = EmployersID, @PersonsID = PersonsID, @eeEventsID = eeEventID,@EffDate =CoverageChangeDate,
				@ProductsID = ProductsID,@CoverageEndDate  = CoverageEndDate,@ApprovalFlag = eeApprovalFlagID from AppPersonCoverage Where AppPersonRecordID = @CoverageID

			if @CallID = 1
				BEGIN
					if @CoverageEndDate is NOT NULL  and @ApprovalFlag = 1 and @EffDate >= convert(smalldatetime,getdate(),101)
						begin
							if exists (Select * from AppPersonCoverage fapc INNER JOIN AppPersonCoverage apc ON fapc.AppPersonRecordID = apc.FlexCreditRecordID
								Where apc.AppPersonRecordID = @CoverageID)
									Update fapc
										Set fapc.CoverageEndDate = @CoverageEndDate
									from AppPersonCoverage fapc INNER JOIN AppPersonCoverage apc 
									ON fapc.AppPersonRecordID = apc.FlexCreditRecordID
									Where apc.AppPersonRecordID = @CoverageID

							if exists (Select * from AppPersonCoverage fapc INNER JOIN AppPersonCoverage apc ON fapc.AppPersonRecordID = apc.ExcessCreditRecordID
								Where apc.AppPersonRecordID = @CoverageID)
									Update fapc
										Set fapc.CoverageEndDate = @CoverageEndDate
									from AppPersonCoverage fapc INNER JOIN AppPersonCoverage apc 
									ON fapc.AppPersonRecordID = apc.ExcessCreditRecordID
									Where apc.AppPersonRecordID = @CoverageID
						end
				END
		END
	Else if @CallID BETWEEN 1 AND 4
		BEGIN
			if @NYFlag = 0
				Select @EmployersID = EmployersID, @PersonsID = PersonsID, @eeEventsID = eeEventID,@EffDate =CoverageChangeDate,
				@ProductsID = ProductsID from PersonCoverage Where PersonsCoverageID = @CoverageID
			Else
				Select @EmployersID = EmployersID, @PersonsID = PersonsID, @eeEventsID = eeEventID,@EffDate =CoverageChangeDate,
				@ProductsID = ProductsID from NextYearPersonCoverage Where PersonsCoverageID = @CoverageID
		END
	Else if @CallID = 5 -- pending Approved record
		BEGIN
			Select @AppRecID = AppPersonRecordID from AppPersonCoverage Where PersonsCoverageID = @CoverageID and eeApprovalFlagID = 1order by DataChangeDate Desc
			
			Select @EmployersID = EmployersID, @PersonsID = PersonsID, @eeEventsID = eeEventID,@EffDate =CoverageChangeDate,
				@ProductsID = ProductsID from AppPersonCoverage Where AppPersonRecordID = @AppRecID
		END

	Select @FlexCreditUsageFlag = FlexCreditUsageFlag, @FlexCreditUpdateFlag = FlexUpdateFlag, @ExcessCreditsFlag  = ExcessCreditsFlag from
	Employers Where EmployersID = @EmployersID

	-- For Family Event , EventDefinitionFlag = 1
	Select @EventDefinitionFlag  = EventDefinitionFlag from eeEvents Where eeEventsID = @eeEventsID
	
	-- this employer supports election based credits, need to filter all the system and other events
	If @FlexCreditUsageFlag in (0) -- Flex not processed or for initial credits only
		BEGIN
			Set @ReturnValue = 0
			RETURN
		END
	
	If @FlexCreditUpdateFlag = 0 -- DO NOTHING
		BEGIN
			Set @ReturnValue = 0
			RETURN
		END
	Else If @FlexCreditUpdateFlag = 2 --  New Hire and Annual Enrollment
		BEGIN
			If @eeEventsID  NOT IN  (1,34,2,31)
				BEGIN
					Set @ReturnValue = 0
					RETURN
				END
		END
	Else If @FlexCreditUpdateFlag = 3 -- Only New Hire
		BEGIN
			If @eeEventsID NOT IN (1,34)
				BEGIN
					Set @ReturnValue = 0
					RETURN
				END
		END
	Else If @FlexCreditUpdateFlag = 4 -- Life Event
		BEGIN
			If @EventDefinitionFlag != 1 
				BEGIN
					Set @ReturnValue = 0
					RETURN
				END
		END
	Else If @FlexCreditUpdateFlag = 5 -- AE
		BEGIN
			If @eeEventsID NOT IN  (2,31) 
				BEGIN
					Set @ReturnValue = 0
					RETURN
				END
		END
	Else If @FlexCreditUpdateFlag = 6 --New Hire and  LIfe Events
		BEGIN
			If @eeEventsID NOT IN  (1,34)  OR @EventDefinitionFlag != 1
				BEGIN
					Set @ReturnValue = 0
					RETURN
				END
		END
	Else If @FlexCreditUpdateFlag = 7 -- AE and Life Events
		BEGIN
			If @eeEventsID NOT IN  (2,31)  OR @EventDefinitionFlag  != 1
				BEGIN
					Set @ReturnValue = 0
					RETURN
				END
		END
	
	
	/** Processing Change -- Determination Whether Rebalance needs to run**/
	--Select 'Ready'	
	If @CallID = 0 --App Pers Regular
		BEGIN
			IF Exists (Select * from AppPersonCoverage apc INNER JOIN Products p ON apc.ProductsID = p.ProductsID
					Where apc.EmployersID = @EmployersID and apc.PersonsID = @PersonsID and 
					CoverageChangeDate >= @EffDate and eeApprovalFlagID = 1 and CoverageEndDate is NULL
					and (p.AllocateCreditsFlag = 1 OR p.EarnCreditsFlag = 1)) 
					BEGIN
						--Select 'Here'	
						Select @EarnCreditsFlag = EarnCreditsFlag, @AllocateCreditsFlag = AllocateCreditsFlag from Products Where
							ProductsID = @ProductsID
						
						if @EarnCreditsFlag  = 1 OR @AllocateCreditsFlag = 1
								Exec stp_RebalanceCredits 0,0,@EmployersID,@PersonsID-- all
					END
			Else
				begin
					if @EffDate <= convert(smalldatetime,getdate(),101)  and @ApprovalFlag = 1  -- if approved and effective
						Exec stp_RebalanceCredits 0,0,@EmployersID,@PersonsID-- all
					Else
						begin
							if @ApprovalFlag = 1 
								BEGIN
									Select @EarnCreditsFlag = EarnCreditsFlag, @AllocateCreditsFlag = AllocateCreditsFlag from Products Where
										ProductsID = @ProductsID
									--Select 'Std Process'

									if (@EarnCreditsFlag = 1 or @AllocateCreditsFlag = 1)
										Exec stp_RebalanceCredits 0,0,@EmployersID,@PersonsID-- all								
								END
						end
				end
		END
	Else If @CallID = 1 -- App Pers Enrollment Mod, Any Benefit Termination ON App
		Exec stp_RebalanceCredits 2,0,@EmployersID,@PersonsID --  AppPersCov
	Else if @CallID = 3 -- Pers Cov Enrollment Mod, BenefitTermination of PersCovg
		BEGIN
			if @NYFlag = 0
				Exec stp_RebalanceCredits 0,0,@EmployersID,@PersonsID -- All CY
			Else
				BEGIN
					Select @EarnCreditsFlag = EarnCreditsFlag, @AllocateCreditsFlag = AllocateCreditsFlag from NextYearProducts Where
						ProductsID = @ProductsID

					if @EarnCreditsFlag = 1
							exec stp_RebalanceCredits 0,1,@EmployersID,@PersonsID
					
					if @EarnCreditsFlag = 0 OR @AllocateCreditsFlag = 1
							exec stp_ProcessExcessCredits 0,1,@CoverageID
				END
		END
	Else if @CallID = 5 -- pending pers coverage record approved
		BEGIN
			--select 'CallID = 5'
			Exec stp_RebalanceCredits 0,0,@EmployersID,@PersonsID
		END
	Set @ReturnValue = 0
END


GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
