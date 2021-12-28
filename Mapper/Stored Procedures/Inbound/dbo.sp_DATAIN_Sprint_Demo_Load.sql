create procedure stage.sp_DATAIN_Sprint_Demo_Load(	@intEmployersID 	as int,
														@intJobsID 			as int,
														@intLogLoadID		as int)
AS
/******************************************************************
Purpose :	This Proc will Load data to DataIn for Sprint Demo Load

Inputs  :   EmployersID
			JobID
			LoadLogID
		
Returns :   None

Authors	:	???

History:	???

			Richard W Collins		06/22/2005		Modified
			Replaced TRUNCATE with DELETE FROM Per TD #4018

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int

SET 		@intEmployersID		= 42
SET			@intJobsID 			= 382
SET			@intLogLoadID 		= -1


exec 		sp_DATAIN_Sprint_Demo_Load 	@intEmployersID, @intJobsID
*******************************************************************/
SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intLogLoadID	int
	SET @intEmployersID = 	42
	SET @intJobsID = 		382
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


/************************************************************
		Delete	Employee Data from BAFFInEmployees
************************************************************/
DELETE FROM BAFFInEmployees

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


-- HireDate
UPDATE	E
SET		[HireDate] = SUBSTRING([HireDate], 1, 2) + '/' + SUBSTRING([HireDate], 3, 2) + '/' + RIGHT([HireDate], 4)
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([HireDate]))) = 8


-- ClassDate
UPDATE	E
SET		[ClassDate] = SUBSTRING([ClassDate], 1, 2) + '/' + SUBSTRING([ClassDate], 3, 2) + '/' + RIGHT([ClassDate], 4)
FROM	BAFFInEmployees AS E
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([ClassDate]))) = 8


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


-- Set ClassDate equal to HireDate if ClassDate is earlier than HireDate
UPDATE	E
SET		[ClassDate] = [HireDate]
FROM	BAFFInEmployees AS E
WHERE	E.[mapJobsID] = @intJobsID
AND		CAST(E.[HireDate] AS datetime) > CAST(E.[ClassDate] AS datetime)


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
