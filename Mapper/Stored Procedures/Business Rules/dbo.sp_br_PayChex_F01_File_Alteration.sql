create procedure stage.sp_br_PayChex_F01_File_Alteration
		(
				@intEmployersID as int,
				@intJobsID 		as int
		)

AS

/******************************************************************
Purpose :   This Proc will alter select data from the PayChex file
			
Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Bobby Viall		04/29/2010	

History:	

	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 2027
	SET @intJobsID 				= 1391


EXEC sp_br_PayChex_F01_File_Alteration @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(800)
DECLARE	@varSPName		varchar(255)
DECLARE @varLogMsg		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 2027
	SET @intJobsID 				= 1391

*/

SET NOCOUNT ON

SET @varLogMsg = 'Purge DataOut tables.'

DELETE FROM DataOutPayDedStandardHeader
DELETE FROM DataOutPayDedStandardDetailCC

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	


--*** Initial Header Processing ***--

SET @varLogMsg = 'Insert header data into DataOut header table.'

INSERT INTO DataOutPayDedStandardHeader
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		LOB,
		CompanyID,
		CycleDate,
		--Filler1,
		InsuredCnt,
		--Filler2,
		Invoice,
		--Filler3,
		BillFromDate,
		BillToDate,
		DeliveryLayout,
		EmployeeDrawAmtHdr,
		--Filler4,
		HdrRecordCnt,
		--Filler5,
		HdrControlNbr,
		ErrorFlag,
		ActionFlag
	)
SELECT	mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		Substring(Field1, 1, 4),		-- PayrollLOB
		Substring(Field1, 5, 8),		-- PayrollCompanyID
		Substring(Field1, 13, 10),		-- PayrollCycleDate
		--Filler1,
		Substring(Field1, 24, 9),		-- PayrollInsuredCnt
		--Filler2,
		Substring(Field1, 34, 11),		-- PayrollInvoice
		--Filler3,
		Substring(Field1, 46, 10),		-- PayrollBillFromDate
		Substring(Field1, 56, 10),		-- PayrollBillToDate
		Substring(Field1, 66, 2),		-- PayrollDeliveryLayout
		Substring(Field1, 68, 13),		-- PayrollEmployeeDrawAmtHdr
		--Filler4,
		Substring(Field1, 82, 9),		-- PayrollHdrRecordCnt
		--Filler5,
		Substring(Field1, 98, 3),		-- PayrollHdrControlNbr
		ErrorFlag,
		ActionFlag
FROM	DataInGeneric
WHERE	mapJobsID			= @intJobsID
	AND	(	Left(Field1, 4) = 'GLTC'
		OR	Left(Field1, 3) = 'STD'	)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



--*** Detail Processing ***--

SET @varLogMsg = 'Insert detail data into DataOut detail table.'

INSERT INTO DataOutPayDedStandardDetailCC
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		--RecordID,
		EmployeeID,
		EmployeeRecInd,
		EmployeeDrawAmt,
		SpouseEffDate,
		--Filler5,
		EmployeeName,
		--Filler7,
		RecordType,
		ErrorFlag,
		ActionFlag
	)
SELECT	mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		--RecordID,
		Substring(Field1, 1, 20),	-- PayrollEmployeeID
		Substring(Field1, 21, 1),	-- PayrollEmployeeRecInd
		Substring(Field1, 22, 11),	-- PayrollEmployeeDrawAmt
		Substring(Field1, 33, 10),	-- PayrollSpouseEffDate
		-- Filler5
		Substring(Field1, 54, 45),	-- PayrollEmployeeName
		-- Filler7
		Substring(Field1, 100, 1),	-- PayrollRecordType
		ErrorFlag,
		ActionFlag
FROM	DataInGeneric
WHERE	mapJobsID					= @intJobsID
	AND	LEFT(Field1, 4)				!= 'GLTC'
	AND	LEFT(Field1, 3)				!= 'STD'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
	
	
SET @varLogMsg = 'Update PayrollCycleDate to the last Friday of the month in DataOut header table.'

DECLARE	@dteFileDate			smalldatetime
DECLARE	@dteFirstDayOfNextMonth	smalldatetime
DECLARE	@dteLastFridayOfMonth	smalldatetime
DECLARE	@varYear				varchar(4)
DECLARE	@varMonth				varchar(2)

SELECT	@dteFileDate			= CycleDate FROM DataOutPayDedStandardHeader WHERE mapJobsID = @intJobsID
SELECT	@varYear				= Year(@dteFileDate)
SELECT	@varMonth				= Month(DateAdd(m,1,@dteFileDate))
IF		@varMonth		= 1
	BEGIN
		SET @varYear	= Cast(@varYear AS int) + 1
	END
SELECT	@dteFirstDayOfNextMonth = @varYear + '-' + @varMonth + '-1'
SELECT	@dteLastFridayOfMonth	= DateAdd(d, -1 - DatePart(Weekday, @dteFirstDayOfNextMonth) % 7, @dteFirstDayOfNextMonth)

UPDATE	DataOutPayDedStandardHeader
SET		CycleDate	= CONVERT(VARCHAR(10), @dteLastFridayOfMonth, 120)
WHERE	mapJobsID	= @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
	

SET NOCOUNT OFF

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem with ' + @varLogMsg
			ELSE 'General Error at ' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
