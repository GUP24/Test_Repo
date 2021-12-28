if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[stp_I_ExchangeSavePersonCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_I_ExchangeSavePersonCoverage]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

CREATE PROCEDURE dbo.stp_I_ExchangeSavePersonCoverage
	@CoverageBeginDate smalldatetime,
	@PayPeriodCostPre decimal(18,2),
	@PayPeriodCostPost decimal(18,2),
	@MonthlyCostPre decimal(18,2),
	@MonthlyCostPost decimal(18,2),
	@MonthlyPremium decimal(18,2),
	@PersonsID int,
	@ProductsID int,
	@Status varchar(25),
	@SessionID varchar(200)
AS
/********************************************************************************
FOR:		stp_I_ExchangeSavePersonCoverage
VERSION: 1.0
DATE CREATED:	3/31/2006
AUTHOR: 	Carlis Knight
PURPOSE:	Save the VWB election in either CY or NY

DATE		MODIFIED BY	DESCRIPTION
7/28/2006	Subhash		6032 - Check for event requiring admin approval
***********************************************************************************/

SET NOCOUNT ON

--Begin Test Data Section
/*
DECLARE @CoverageBeginDate smalldatetime,
	@PayPeriodCostPre decimal(18,2),
	@PayPeriodCostPost decimal(18,2),
	@MonthlyCostPre decimal(18,2),
	@MonthlyCostPost decimal(18,2),
	@MonthlyPremium decimal(18,2),
	@PersonsID int,
	@ProductsID int,
	@Status varchar(25),
	@SessionID varchar(200)
SELECT	@CoverageBeginDate = '7/1/2006',
	@PayPeriodCostPre = 0,
	@PayPeriodCostPost = 32.08,
	@MonthlyCostPre = 0,
	@MonthlyCostPost = 32.08,
	@MonthlyPremium = 32.08,
	@PersonsID = 218385,
	@ProductsID = 2134,
	@Status = 'Completed',
	@SessionID = '4f97fb65-727d-4a09-9941-6c07c0304640'
*/
--End Test Data Section

DECLARE	@eeEventsID int,
	@EmployersID int,
	@TaxFlag tinyint,
	@AuditLogonID int,
	@OptionsID int,
	@EventDate smalldatetime,
	@intCode smallint,
	@datEffDate smalldatetime,
	@intPerCovID int,
	@intAppPerrecordID int,
	@intEffEventID int,
	@dtEffEventDate smalldatetime,
	@strErrorMessage varchar(100),
	@ProofRequired int,
	@CertificationName varchar(100),
	@ApprovalStatus varchar(10),
	@ProofReqDate smalldatetime,
	@EventCloseDate smalldatetime,
	@GracePeriod int,
	@HireDate smalldatetime

--Determine the value of the tax flag
IF 	((@PayPeriodCostPre <= 0 OR @PayPeriodCostPre IS NULL) AND @PayPeriodCostPost > 0)
	SET @TaxFlag = 0
ELSE IF ((@PayPeriodCostPost <= 0 OR @PayPeriodCostPost IS NULL) AND @PayPeriodCostPre > 0)
	SET @TaxFlag = 1
ELSE IF	(@PayPeriodCostPre > 0 AND @PayPeriodCostPost > 0)
	SET @TaxFlag = 3
ELSE
	SET @TaxFlag = 2

--Get other values necessary values for the save
SELECT	@eeEventsID = PI_Campus_Events_ID, 
	@EmployersID = p.EmployersID,
	@AuditLogonID = s.PI_Audit_Logon_ID,
	@EventDate = getdate(),
	@HireDate = p.HireDate
FROM	Persons p
	INNER JOIN Exg_Session_Info s ON p.PersonsID = s.PI_Campus_Persons_ID
WHERE	p.PersonsID = @PersonsID
	AND PI_Session_ID = @SessionID

-- events 2 and 31 are the AE events
IF	@eeEventsID IN (2, 31)
	BEGIN
		SELECT	@OptionsID = o.OptionsID
		FROM	NextYearOptions o
			INNER JOIN Exg_Column_Map m ON o.OptionsID = m.PI_Campus_Value
			INNER JOIN ee_Column eeC on m.EE_Column_ID = eeC.EE_Column_ID
			INNER JOIN ee_Table eeT on eeC.EE_Table_ID = eeT.EE_Table_ID
		WHERE	o.ProductsID = @ProductsID
			AND m.PI_Third_Party_Value = @Status
			AND eeT.EE_Table_Name = 'NextYearOptions'

		IF @OptionsID IS NULL
			DELETE NextYearPersonCoverage WHERE PersonsID = @PersonsID AND ProductsID = @ProductsID
		ELSE
			EXEC stp_SaveNYPersonCoverage
				@EffectiveDate = @CoverageBeginDate,
				@PersonsID = @PersonsID,
				@EventsID = @eeEventsID,
				@EventDate = @EventDate,
				@EmployersID = @EmployersID,
				@ProductsID = @ProductsID,
				@OptionsID = @OptionsID,
				@EmptyFlag = 0,
				@TaxFlag = @TaxFlag,
				@EOIRequiredFlag = 'False',
				@Volume = 0,
				@PayPeriodCostPre = @PayPeriodCostPre,
				@GoalAmount = 0,
				@Rate = 0,
				@Premium = @MonthlyPremium,
				@MonthlyCostPre = @MonthlyCostPre,
				@ApprovalFlag = "Approved",
				@AuditLogonID = @AuditLogonID,
				@PayPeriodCostPost = @PayPeriodCostPost,
				@MonthlyCostPost = @MonthlyCostPost,
				@intCode = @intCode OUTPUT,
				@datEffDate = @datEffDate OUTPUT,
				@intPerCovID = @intPerCovID OUTPUT
	END
ELSE
	BEGIN
		SELECT	@OptionsID = o.OptionsID
		FROM	Options o
			INNER JOIN Exg_Column_Map m ON o.OptionsID = m.PI_Campus_Value
			INNER JOIN ee_Column eeC on m.EE_Column_ID = eeC.EE_Column_ID
			INNER JOIN ee_Table eeT on eeC.EE_Table_ID = eeT.EE_Table_ID
		WHERE	o.ProductsID = @ProductsID
			AND m.PI_Third_Party_Value = @Status
			AND eeT.EE_Table_Name = 'Options'

		Select 	@GracePeriod = ISNULL(GracePeriod,0),
			@CertificationName = CertificationName,	
			@ProofRequired = ProofRequired
		from	EmployersEvents
		Where	EmployersID = @EmployersID
			And eeEventsID = @eeEventsID

		-- New Hire/New Hire By Admin events supported for enrollment
		Set @EventDate = @HireDate
		Set @EventCloseDate = Dateadd(day,@GracePeriod,@HireDate) 
	

		If @ProofRequired = 1 -- pend with proof
		begin
			set @ApprovalStatus = "Pending"
			set @ProofReqDate = @EventCloseDate
		end
		Else if @ProofRequired = 2 -- pend without proof
		begin
			set @ApprovalStatus = "Pending"
			set @CertificationName = NULL
			set @ProofReqDate = ''
		end
		Else -- approved
		begin
			set @ApprovalStatus = "Approved"
			set @CertificationName = NULL
			set @ProofReqDate = NULL
		end
		
		IF @OptionsID IS NULL
			DELETE AppPersonCoverage WHERE PersonsID = @PersonsID AND ProductsID = @ProductsID
		ELSE
			EXEC stp_SavePersonCoverage
				@EffectiveDate = @CoverageBeginDate,
				@PersonsID = @PersonsID,
				@EventsID = @eeEventsID,
				@EventDate = @EventDate,
				@EmployersID = @EmployersID,
				@ProductsID = @ProductsID,
				@OptionsID = @OptionsID,
				@EmptyFlag = 0,
				@TaxFlag = @TaxFlag,
				@EOIRequiredFlag = 'False',
				@Volume = 0,
				@PayPeriodCostPre = @PayPeriodCostPre,
				@GoalAmount = 0,
				@Rate = 0,
				@Premium = @MonthlyPremium,
				@MonthlyCostPre = @MonthlyCostPre,
				@ApprovalFlag = @ApprovalStatus,
				@ProofDocument = @CertificationName,
				@ProofRequiredDate = @ProofReqDate,
				@AuditLogonID = @AuditLogonID,
				@PayPeriodCostPost = @PayPeriodCostPost,
				@MonthlyCostPost = @MonthlyCostPost,
				@intCode = @intCode OUTPUT,
				@intAppPerrecordID = @intAppPerrecordID OUTPUT,
				@datEffDate = @datEffDate OUTPUT,
				@intPerCovID = @intPerCovID OUTPUT,
				@intEffEventID = @intEffEventID OUTPUT,
				@dtEffEventDate = @dtEffEventDate OUTPUT
	END

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO
