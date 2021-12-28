create procedure stage.sp_DATAIN_Sprint_Census_Load(	@intEmployersID 	as int,
														@intJobsID 			as int,
														@intLogLoadID		as int)
AS
/******************************************************************
Purpose :	This Proc will Load data to DataIn for Sprint Census Load

Inputs  :   EmployersID
			JobID
			LoadLogID
		
Returns :   None

Authors	:	???

History:	???

			Richard W Collins		08/24/2005		Modified
			Replaced TRUNCATE with DELETE FROM Per TD #4018

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int

SET 		@intEmployersID		= 42
SET			@intJobsID 			= 381
SET			@intLogLoadID 		= -1


exec 		sp_DATAIN_Sprint_Census_Load 	@intEmployersID, @intJobsID
*******************************************************************/
SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intLogLoadID	int
	SET @intEmployersID = 	42
	SET @intJobsID = 		381
	SET	@intLogLoadID		= -1
*/

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)


/************************************************************
		Foreign Country Address
************************************************************/
UPDATE	DI
SET		[ForeignAddressInd] = 'F'
FROM	DataInSprintMetLife AS DI
WHERE	[mapJobsID] = @intJobsID
AND		[State] = 'GU'


UPDATE	DI
SET		[State] = 'FC',
		[ZipCode] = '99999'
FROM	DataInSprintMetLife AS DI
WHERE	[mapJobsID] = @intJobsID
AND		[ForeignAddressInd] = 'F'


UPDATE	EC
SET		BENEFITEFFECTIVEDATE = CONVERT(varchar,CAST(BENEFITEFFECTIVEDATE as DATETIME),101),
		SIGNATUREDATE = CONVERT(varchar,CAST(SIGNATUREDATE as DATETIME),101),
		EFFECTIVEDATE = CONVERT(varchar,CAST(EFFECTIVEDATE as DATETIME),101)
FROM	DataInSprintMetLifeEC EC




/************************************************************
		Delete	Employee Data from BAFFInEmployees
************************************************************/
DELETE FROM BAFFInEmployees 		
DELETE FROM BAFFInEmployeeCoverage 	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/************************************************************
		Insert new Employee Data for BAFFInEmployees
************************************************************/
EXEC sp_br_DynamicMapping @intEmployersID, @intJobsID, @intLogLoadID, 1
		

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/************************************************************
		Business Rules
************************************************************/
-- SSN
UPDATE	E
SET		[SSN] = SUBSTRING([SSN], 3, 3) + '-' + SUBSTRING([SSN], 6, 2) + '-' + RIGHT([SSN], 4)
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([SSN]))) >= 11


-- DateOfBirth
UPDATE	E
SET		[DateOfBirth] = SUBSTRING([DateOfBirth], 1, 2) + '/' + SUBSTRING([DateOfBirth], 3, 2) + '/' + RIGHT([DateOfBirth], 4)
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([DateOfBirth]))) = 8


-- AdjustedHireDate
UPDATE	E
SET		[AdjustedHireDate] = SUBSTRING([AdjustedHireDate], 1, 2) + '/' + SUBSTRING([AdjustedHireDate], 3, 2) + '/' + RIGHT([AdjustedHireDate], 4)
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([AdjustedHireDate]))) = 8


-- AddressChangeDate
UPDATE	E
SET		[AddressChangeDate] = SUBSTRING([AddressChangeDate], 1, 2) + '/' + SUBSTRING([AddressChangeDate], 3, 2) + '/' + RIGHT([AddressChangeDate], 4)
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([AddressChangeDate]))) = 8


-- LocationChangeDate
UPDATE	E
SET		[LocationChangeDate] = SUBSTRING([LocationChangeDate], 1, 2) + '/' + SUBSTRING([LocationChangeDate], 3, 2) + '/' + RIGHT([LocationChangeDate], 4)
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([LocationChangeDate]))) = 8


-- Zip Code
UPDATE	E
SET		[Zip] = 
			CASE
				WHEN LEN(LTRIM(RTRIM([Zip]))) >= 9 THEN	LEFT([Zip], 5)
				ELSE [Zip]
			END,
		[ZipExt] = 
			CASE
				WHEN LEN(LTRIM(RTRIM([ZipExt]))) >= 9 THEN	RIGHT([ZipExt], 4)
				ELSE Null
			END
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID



/**********
Update the EC Table
**********/
	
	--SSN
UPDATE	EC
SET		SSN = '00000000' + SSN
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID

UPDATE	EC
SET		SSN = RIGHT(SSN,9)
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID

UPDATE	EC
SET		[SSN] = SUBSTRING([SSN], 1, 3) + '-' + SUBSTRING([SSN], 4, 2) + '-' + RIGHT([SSN], 4)
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID

	--Costs
EXEC sp_br_CostConversionReverse  @intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'MonthlyPremium'
EXEC sp_br_CostConversionReverse  @intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'MonthlyCostPosttax'

--Update the costs by dividing by 100
UPDATE	EC
SET		MonthlyPremium = CAST(MonthlyPremium as numeric),
		MonthlyCostPosttax = CAST(MonthlyCostPosttax as numeric)
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID

UPDATE	EC
SET		MonthlyPremium = SUBSTRING(MonthlyPremium,1, LEN(MonthlyPremium) - 2) + '.' + RIGHT(MonthlyPremium,2)
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID
AND		LEN(MonthlyPremium) > 2
AND 	MonthlyPremium != '0'

UPDATE	EC
SET		MonthlyCostPosttax = SUBSTRING(MonthlyCostPosttax,1, LEN(MonthlyCostPosttax) - 2) + '.' + RIGHT(MonthlyCostPosttax,2)
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID
AND		LEN(MonthlyCostPosttax) > 2
AND 	MonthlyCostPosttax != '0'

UPDATE	EC
SET		MonthlyPremium = '.' + MonthlyPremium
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID
AND		LEN(MonthlyPremium) = 2
AND 	MonthlyPremium != '0'

UPDATE	EC
SET		MonthlyCostPosttax = '.' + MonthlyCostPosttax
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID
AND		LEN(MonthlyCostPosttax) = 2
AND 	MonthlyCostPosttax != '0'

UPDATE	EC
SET		MonthlyPremium = '.0' + MonthlyPremium
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID
AND		LEN(MonthlyPremium) = 1
AND 	MonthlyPremium != '0'

UPDATE	EC
SET		MonthlyCostPosttax = '.0' + MonthlyCostPosttax
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID
AND		LEN(MonthlyCostPosttax) = 1
AND 	MonthlyCostPosttax != '0'




UPDATE	EC
SET		PayPeriodCostPosttax = convert(decimal(18,2),MonthlyCostPosttax) * 12 / convert(decimal(18,2),NbOfPayChecks)
FROM	BAFFInEmployeeCoverage EC
		INNER JOIN BAFFInEmployees E ON E.SSN = EC.SSN
		INNER JOIN camPayCycle CPC ON E.PayCycleID = CPC.EmployerKey
WHERE	EC.[mapJobsID] = @intJobsID

UPDATE	EC
SET		MonthlyCostPosttax = CAST(MonthlyCostPosttax as decimal(18,2)),
		PayPeriodCostPosttax = CAST(PayPeriodCostPosttax as decimal(18,2)),
		MonthlyPremium = CAST(MonthlyPremium as decimal(18,2))
FROM	BAFFInEmployeeCoverage EC
WHERE	[mapJobsID] = @intJobsID


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Deleting the BAFFInEmployees Table.'
			WHEN 2 THEN 'Error There was a Problem Inserting data into the BAFFInEmployees Table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
