SET QUOTED_IDENTIFIER OFF SET ANSI_NULLS  ON 
GO

/******************************************************************************************
PROCEDURE NAME:	stp_GetEffectiveDate
AUTHOR:		Srikanth Mannam
DATE CREATED:	06/02/2002
DESCRIPTION:	Calculates effective date based on input parameters
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
07/25/2002	PK		Change the logic to calculate Event EffDate other than Event 29
01/30/2003	PK 		Change Logic for Event ID = 29
03/29/2004	yogesh	added a new waiting rule to the table and the logic to the stored procedure
04/20/2004	Subhash		for system loss and gain event eventdate is returned as effective date
04/26/2004	Subhash		For Time Eligibility Products, base date is considered
11/19/2004	yogesh			TD2152, for time eligibility if eventid = 67 it was not checking for waitingruleid = 0
5/4/2005	yogesh			formatted the output parameter not to return the time, TD#3876
06/22/2009	Subhash		Change the process for Option Waiting rules configuration. QC# 9676
********************************************************************************************/
CREATE PROCEDURE stage.[stp_GetEffectiveDate]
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

SET NOCOUNT ON

sET @HoldEventDate = @datEventDate
SELECT 	@intWaitRuleID = 0
Select 	@datLastTermDate = LastTerminationDate , @datHireDate = HireDate , 
	@intClassID = eeClassID, @datAdjustedHireDate = AdjustedHireDate 
FROM 	Persons 
WHERE 	PersonsID = @intPersonID

SELECT 	@HireDateUseFlag = HireDateUseFlag , @BaseDatePAID = BaseDateForProductAvailibilityID, @PAYear = ProductAvailibilityYears
FROM 	Products 
WHERE 	ProductsID = @intProductsID
--Select 'HireDate', @datHireDate, @datAdjustedHireDate
Set @RehireFlag = 0
if @HireDateUseFlag = 1
	Set @datHireDate = @datAdjustedHireDate
	
IF @datLastTermDate IS NULL
	BEGIN
	--	Select '1'

		SELECT @intWaitRuleID = EffectiveWaitingRuleID ,
				@intEmpWRID = EmployerWaitingRuleID 
					FROM EmployersWaitingRule 
					WHERE EmployersID = @intEmployersID
					AND productID = @intProductsID
					AND eeEventID = 1
					AND RangeClassIDFrom <= @intClassID
					AND RangeClassIDTo >= @intClassID

		IF (@intWaitRuleID IS NULL OR @intWaitRuleID = 0 )
			SET @datTempEffDate = @datHireDate
		ELSE
			Begin
				If (@intOptOptionsID > 0)
				Begin
					SELECT @intWaitRuleID = isnull(EffectiveWaitingRuleID , @intWaitRuleID)
							FROM EmployersOptionWaitingRule 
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

		SELECT @intReinMaxDays = ReInstatementMaxDays, @intNotReinMaxDays = NotReInstatementMaxDays FROM Employers
						WHERE EmployersId = @intEmployersID

		IF @intRHDays > @intReinMaxDays AND @intRHDays <= @intNotReinMaxDays
			BEGIN
		--		Select '3'
				SELECT @intWaitRuleID = EffectiveWaitingRuleID ,
						@intEmpWRID = EmployerWaitingRuleID 
							FROM EmployersWaitingRule 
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
									FROM EmployersOptionWaitingRule 
									WHERE EmployersID = @intEmployersID
									AND OptionsID = @intOptOptionsID
									AND EmployerWaitingRuleID = @intEmpWRID
									AND RangeClassIDFrom <= @intClassID
									AND RangeClassIDTo >= @intClassID
						End
						EXEC stp_CalculateBeginandChangeDate @intWaitRuleID, @datTempHD, @datTempEffDate OUTPUT
					End
				if @intEventID in (1,34) 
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
								SELECT @intWaitRuleID =  EffectiveWaitingRuleID ,
										@intEmpWRID = EmployerWaitingRuleID 
											FROM EmployersWaitingRule 
											WHERE EmployersID = @intEmployersID
											AND productID = @intProductsID
											AND eeEventID = 1
											AND RangeClassIDFrom <= @intClassID
											AND RangeClassIDTo >= @intClassID
				--				Select 'Waiting ruleID', @intWaitRuleID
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
													FROM EmployersOptionWaitingRule 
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
				FROM EmployersWaitingRule 
				WHERE EmployersID = @intEmployersID
				AND productID = @intProductsID
				AND eeEventID = @intEventID
				AND RangeClassIDFrom <= @intClassID
				AND RangeClassIDTo >= @intClassID
		if (@intEventID = 82) and (@intWaitRuleID = 49 OR @intWaitRuleID = 0)
			BEGIN
				Select top 1@datEvtEffDate = PayrollSnapDate from Persons p INNER JOIN PayCycle pc ON p.PayCycleID  = pc.PayCycleID 
					and p.EmployersID = pc.EmployersID
					INNER JOIN PayCalendar pcl ON pc.PayCycleID  = pcl.PayCycleID 
					Where p.PersonsID = @intPersonID and p.EmployersID = @intEmployersID and pcl.PayrollSnapDate > @datEventDate
			END
		Else
			BEGIN
				IF @intWaitRuleID > 0
					BEGIN
						IF @intEventID in (1,34)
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
									FROM EmployersOptionWaitingRule 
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
						If @intEventID  in (1,34)
							SET @datEvtEffDate = @datHireDate
						Else
							SET @datEvtEffDate = getdate()
					END
			END
	END

	--Select 'Event EffDate', @datEvtEffDate
	IF DATEDIFF(day, @datEvtEffDate, @datTempEffDate) > 0
		BEGIN
			SELECT @datEvtEffDate = @datTempEffDate
		END
Set @datEffDate = convert(varchar(10),@datEvtEffDate,101)

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

