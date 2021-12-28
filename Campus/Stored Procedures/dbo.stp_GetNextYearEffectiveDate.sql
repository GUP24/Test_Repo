SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO

/******************************************************************************************
PROCEDURE NAME:	stp_GetNextYearEffectiveDate
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/02/2002
DESCRIPTION:	Calculates effective date based on input parameters
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
04/20/2004	Subhash		for system loss and gain event eventdate is returned as effective date
04/26/2004	Subhash		For Time Eligibility Products, base date is considered
06/22/2009	Subhash		Change the process for Option Waiting rules configuration. QC# 9676
********************************************************************************************/
CREATE PROCEDURE stage.[stp_GetNextYearEffectiveDate]
(
	@intPersonID	INT,
	@intEmployersID	INT,
	@intProductsID	INT,
	@intEventID	INT,
	@datEventDate	DATETIME,
	@datOptEffDate	DATETIME = NULL,
	@datEffDate	DATETIME OUTPUT,
	@intOptOptionsID INT = 0
)
AS
declare @ProductPlanStartDate smalldatetime

DECLARE	@datLastTermDate 	SMALLDATETIME,
	@datHireDate 		SMALLDATETIME,
	@intWaitRuleID 		TINYINT,
	@datTempEffDate 	SMALLDATETIME,
	@intRHDays 		SMALLINT,
	@intClassID		SMALLINT,
	@datEvtEffDate		SMALLDATETIME,
	@intReinMaxDays		SMALLINT,
	@intNotReinMaxDays	SMALLINT,
	@datAdjustedHireDate	SMALLDATETIME,
	@HireDateUseFlag	TINYINT,
	@HoldEventDate 		SMALLDATETIME,
	@RehireFlag		TINYINT,
	@BaseDatePAID		INT,
	@PAYear			INT,
	@BaseDate		SMALLDATETIME,
	@datTempHD		SMALLDATETIME,
	@intEmpWRID		INT
    
sET @HoldEventDate = @datEventDate
SELECT 	@intWaitRuleID = 0
Select 	@datLastTermDate = LastTerminationDate , @datHireDate = HireDate , 
    	@intClassID = eeClassID, @datAdjustedHireDate = AdjustedHireDate 
FROM 	Persons 
WHERE 	PersonsID = @intPersonID

SELECT 	@HireDateUseFlag = HireDateUseFlag, @BaseDatePAID = BaseDateForProductAvailibilityID, @PAYear = ProductAvailibilityYears 
FROM 	NextYearProducts 
WHERE 	ProductsID = @intProductsID
--Select 'HireDate', @datHireDate, @datAdjustedHireDate
Set @RehireFlag = 0
if @HireDateUseFlag = 1
	Set @datHireDate = @datAdjustedHireDate

IF @datLastTermDate IS NULL
BEGIN
--	Select '1'
	SELECT @intWaitRuleID = EffectiveWaitingRuleID,
			@intEmpWRID = EmployerWaitingRuleID  
	FROM NextYearEmployersWaitingRule 
	WHERE EmployersID = @intEmployersID
	AND productID = @intProductsID
	AND eeEventID = 1
	AND RangeClassIDFrom <= @intClassID
	AND RangeClassIDTo >= @intClassID
	
	IF @intWaitRuleID IS NULL OR @intWaitRuleID = 0 
		SET @datTempEffDate = @datHireDate
	ELSE
		Begin
			If (@intOptOptionsID > 0)
			Begin
				SELECT @intWaitRuleID = isnull(EffectiveWaitingRuleID , @intWaitRuleID)
				FROM NextYearEmployersOptionWaitingRule 
				WHERE EmployersID = @intEmployersID
					AND OptionsID = @intOptOptionsID
					AND EmployerWaitingRuleID = @intEmpWRID
					AND RangeClassIDFrom <= @intClassID
					AND RangeClassIDTo >= @intClassID
			End
			EXEC stp_CalculateBeginandChangeDate @intWaitRuleID, @datHireDate, @datTempEffDate OUTPUT
		End
END
ELSE
BEGIN
--	Select '2'
	SELECT @intRHDays = DATEDIFF(day, @datLastTermDate, @datHireDate)

	SELECT @intReinMaxDays = ReInstatementMaxDays, @intNotReinMaxDays = NotReInstatementMaxDays 
	FROM Employers
	WHERE EmployersId = @intEmployersID

	IF @intRHDays > @intReinMaxDays AND @intRHDays <= @intNotReinMaxDays
	BEGIN
--		Select '3'
		SELECT @intWaitRuleID = EffectiveWaitingRuleID ,
				@intEmpWRID = EmployerWaitingRuleID 
		FROM NextYearEmployersWaitingRule 
		WHERE EmployersID = @intEmployersID
		AND productID = @intProductsID
		AND eeEventID = 57
		AND RangeClassIDFrom <= @intClassID
		AND RangeClassIDTo >= @intClassID

		if @BaseDatePAID > 0 
		Begin -- For New Hires, waiting rule applied after the product availability date
			if @BaseDatePAID = 1
				Select @BaseDate = @datHireDate
			Else if @BaseDatePAID = 2
				Select @BaseDate = @datAdjustedHireDate
		
			Select @datTempHD = dateAdd(month,@PAYear,@BaseDate)
		End
		else
		Begin
			set @datTempHD = @datHireDate
		End

		if @intWaitRuleID is null or @intWaitRuleID = 0 
			SET @datTempEffDate = @datTempHD
   		else
			Begin
				If (@intOptOptionsID > 0)
				Begin
					SELECT @intWaitRuleID = isnull(EffectiveWaitingRuleID , @intWaitRuleID)
					FROM NextYearEmployersOptionWaitingRule 
					WHERE EmployersID = @intEmployersID
						AND OptionsID = @intOptOptionsID
						AND EmployerWaitingRuleID = @intEmpWRID
						AND RangeClassIDFrom <= @intClassID
						AND RangeClassIDTo >= @intClassID
				End
				EXEC stp_CalculateBeginandChangeDate @intWaitRuleID, @datTempHD, @datTempEffDate OUTPUT
			End

		if @intEventID = 1 or @intEventID = 34 
			Set @RehireFlag = 1
	END
   	ELSE
	BEGIN
--		Select '4'
		IF @intRHDays <= @intReinMaxDays
		BEGIN
			SELECT @datTempEffDate = @datEventDate
		END
		ELSE
		BEGIN
    		IF @intRHDays > @intNotReinMaxDays
			BEGIN
    			SELECT @intWaitRuleID = EffectiveWaitingRuleID ,
						@intEmpWRID = EmployerWaitingRuleID 
				FROM NextYearEmployersWaitingRule 
				WHERE EmployersID = @intEmployersID
						AND productID = @intProductsID
						AND eeEventID = 1
						AND RangeClassIDFrom <= @intClassID
						AND RangeClassIDTo >= @intClassID

				if @BaseDatePAID > 0 
				Begin -- For New Hires, waiting rule applied after the product availability date
					if @BaseDatePAID = 1
						Select @BaseDate = @datHireDate
					Else if @BaseDatePAID = 2
						Select @BaseDate = @datAdjustedHireDate
				
					Select @datTempHD = dateAdd(month,@PAYear,@BaseDate)
				End
				else
				Begin
					set @datTempHD = @datHireDate
				End
--				Select 'Waiting ruleID', @intWaitRuleID
				if @intWaitRuleID is null or @intWaitRuleID = 0 
					SET @datTempEffDate = @datTempHD
				else
					Begin
						If (@intOptOptionsID > 0)
						Begin
							SELECT @intWaitRuleID = isnull(EffectiveWaitingRuleID , @intWaitRuleID)
							FROM NextYearEmployersOptionWaitingRule 
							WHERE EmployersID = @intEmployersID
								AND OptionsID = @intOptOptionsID
								AND EmployerWaitingRuleID = @intEmpWRID
								AND RangeClassIDFrom <= @intClassID
								AND RangeClassIDTo >= @intClassID
						End
						EXEC stp_CalculateBeginandChangeDate @intWaitRuleID, @datTempHD, @datTempEffDate OUTPUT
					End
			END
		END
	END	
END

    if @RehireFlag = 1
    	Begin
    		Set @datEffDate = @datTempEffDate
    		Return
    	End
    
    --Select 'New Hire EffDate', @datTempEffDate
    if @intEventID = 29
    	Begin
    	IF @datOptEffDate IS NULL or datediff(day,@datOptEffDate,'1/1/1900') = 0
    		Begin
    			Set @datEvtEffDate = getdate()
    		End
    	Else
    		Begin
    			Set @datEvtEffDate = @datOptEffDate
    		End
    	End
    Else
    	Begin
    	SELECT @intWaitRuleID = 0
    	SELECT @intWaitRuleID = EffectiveWaitingRuleID ,
				@intEmpWRID = EmployerWaitingRuleID 
		FROM NextYearEmployersWaitingRule 
		WHERE EmployersID = @intEmployersID
			AND productID = @intProductsID
			AND eeEventID = @intEventID
			AND RangeClassIDFrom <= @intClassID
			AND RangeClassIDTo >= @intClassID
    	IF @intWaitRuleID > 0
    		BEGIN
    		IF @intEventID = 1 or @intEventID = 34
    			BEGIN
	    			SELECT @datEventDate = @datHireDate
				if @BaseDatePAID > 0 
				Begin -- For New Hires, waiting rule applied after the product availability date
					if @BaseDatePAID = 1
						Select @BaseDate = @datHireDate
					Else if @BaseDatePAID = 2
						Select @BaseDate = @datAdjustedHireDate
				
					Select @datEventDate = dateAdd(month,@PAYear,@BaseDate)
				End
    			END
				If (@intOptOptionsID > 0)
				Begin
					SELECT @intWaitRuleID = isnull(EffectiveWaitingRuleID , @intWaitRuleID)
					FROM NextYearEmployersOptionWaitingRule 
					WHERE EmployersID = @intEmployersID
						AND OptionsID = @intOptOptionsID
						AND EmployerWaitingRuleID = @intEmpWRID
						AND RangeClassIDFrom <= @intClassID
						AND RangeClassIDTo >= @intClassID
				End
    			EXEC stp_CalculateBeginandChangeDate @intWaitRuleID, @datEventDate, @datEvtEffDate OUTPUT
    		END
    	ELSE
    		BEGIN
    		SELECT @datEvtEffDate = @datHireDate
    		END
    	END
    --Select 'Event EffDate', @datEvtEffDate
    IF DATEDIFF(day, @datEvtEffDate, @datTempEffDate) > 0
    	BEGIN
    	SELECT @datEvtEffDate = @datTempEffDate
    	END
    Set @datEffDate = @datEvtEffDate

	/** END NEW CODE **/
	
	/** OLD CODE COPIED OVER START **/
    select @ProductPlanStartDate = ProductPlanStartDate from NextYearProducts where ProductsID = @intProductsID and EmployersID = @intEmployersID
    --Select @ProductPlanStartDate
    if @ProductPlanStartDate is not null
    begin
        if DATEDIFF(day, @datEffDate, @ProductPlanStartDate) > 0
        begin
            Set @datEffDate = @ProductPlanStartDate
        end
    end
    	/** OLD CODE COPIED OVER END **/
    
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO


