create procedure stage.sp_br_HHMI_F01_LTC_Payroll_Merge
		(
				@intEmployersID as int,
				@intJobsID 		as int
		)

AS

/******************************************************************
Purpose :   This Proc will merge data between inbound LTC files into 
			a single outbound LTC combined table
			
Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Bobby Viall		03/04/2010	

History:	

	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 2011
	SET @intJobsID 				= 1377


EXEC sp_br_HHMI_F01_LTC_Payroll_Merge @intEmployersID, @intJobsID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(800)
DECLARE	@varSPName		varchar(255)
DECLARE @varLogMsg		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 2011
	SET @intJobsID 				= 1377

*/

SET NOCOUNT ON

SET @varLogMsg = 'Purge DataOut tables.'

DELETE FROM DataOutHHMILTCPayrollHeader
DELETE FROM DataOutHHMILTCPayrollDetail

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END


--*** Initial Header Processing ***--

SET @varLogMsg = 'Insert LTC header data into combined DataOut header table.'

INSERT INTO DataOutHHMILTCPayrollHeader
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PayrollLOB,
		PayrollCompanyID,
		PayrollCycleDate,
		--Filler1,
		PayrollInsuredCnt,
		--Filler2,
		PayrollInvoice,
		--Filler3,
		PayrollBillFromDate,
		PayrollBillToDate,
		PayrollDeliveryLayout,
		PayrollEmployeeDrawAmtHdr,
		--Filler4,
		PayrollHdrRecordCnt,
		--Filler5,
		PayrollHdrControlNbr,
		ErrorFlag,
		ActionFlag
	)
SELECT	mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		Substring(Field1, 1, 4) AS 'PayrollLOB', 
		Substring(Field1, 5, 8) AS 'PayrollCompanyID',
		Substring(Field1, 13, 10) AS 'PayrollCycleDate',
		--Filler1,
		Substring(Field1, 24, 9) AS 'PayrollInsuredCnt',
		--Filler2,
		Substring(Field1, 34, 11) AS 'PayrollInvoice',
		--Filler3,
		Substring(Field1, 46, 10) AS 'PayrollBillFromDate',
		Substring(Field1, 56, 10) AS 'PayrollBillToDate',
		Substring(Field1, 66, 2) AS 'PayrollDeliveryLayout',
		Substring(Field1, 68, 13) AS 'PayrollEmployeeDrawAmtHdr',
		--Filler4,
		Substring(Field1, 82, 9) AS 'PayrollHdrRecordCnt',
		--Filler5,
		Substring(Field1, 98, 3) AS 'PayrollHdrControlNbr',	
		ErrorFlag,
		ActionFlag
FROM	DataInGeneric
WHERE	mapJobsID		= @intJobsID
	AND	Left(Field1, 4) = 'GLTC'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



--*** Detail Processing ***--

SET @varLogMsg = 'Insert LTC ER detail data into combined DataOut detail table.'

INSERT INTO DataOutHHMILTCPayrollDetail
	(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		--RecordID,
		PayrollEmployeeID,
		PayrollSpouseDrawAmt,
		--Filler1,
		PayrollEmployeeRecInd,
		PayrollEmployeeDrawAmt,
		PayrollSpouseEffDate,
		--Filler2,
		PayrollEmployerFundAmt,
		PayrollEmployeeName,
		--Filler3,
		PayrollRecordType,
		ErrorFlag,
		ActionFlag
	)
SELECT	mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		--RecordID,
		Substring(LTrim(Field1), 1, 10),	-- PayrollEmployeeID
		RIGHT(REPLICATE('0', 8), 8),		-- PayrollSpouseDrawAmt
		--RIGHT(REPLICATE('', 2), 2),		-- Filler1
		RIGHT(REPLICATE('', 1), 1),			-- PayrollEmployeeRecInd
		RIGHT(REPLICATE('0', 11), 11),		-- PayrollEmployeeDrawAmt
		RIGHT(REPLICATE('', 10), 10),		-- PayrollSpouseEffDate
		--RIGHT(REPLICATE('', 3), 3),		-- Filler2
		Substring(Field1, 25, 8),			-- PayrollEmployerFundAmt
		Substring(Field1, 34, 45),			-- PayrollEmployeeName
		--RIGHT(REPLICATE('', 1), 1),		-- Filler3
		Substring(Field1, 100, 1),			-- PayrollRecordType
		ErrorFlag,
		ActionFlag
FROM	DataInGeneric
WHERE	mapJobsID					= @intJobsID
	AND	LEFT(Field1, 4)				!= 'GLTC'
	AND	Substring(Field1, 21, 1)	= ''

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Update DataOut detail data for combination EE & SP records (position 21 = 1 AND position 21 = 3).'

UPDATE	DO
SET		--PayrollEmployeeID			= Substring(LTrim(EE.Field1), 1, 10),	-- no need to update EmployeeID with the same EmployeeID
		PayrollSpouseDrawAmt		= Substring(SP.Field1, 25, 8),			-- set to SpouseDrawAmt from SP record
		PayrollEmployeeRecInd		= '2',									-- set to '2' to indicate existence of corresponding combination EE & SP records
		PayrollEmployeeDrawAmt		= Substring(EE.Field1, 22, 11),			-- set to EmployeeDrawAmt from EE record
		PayrollSpouseEffDate		= Substring(SP.Field1, 33, 10),			-- set to SpouseEffDate from SP record
		PayrollEmployerFundAmt		= Substring(ER.Field1, 25, 8),			-- set to EmployeeDrawAmt from ER record
		--PayrollEmployeeName		= Substring(EE.Field1, 54, 45)			-- no need to update EmployeeName with the same EmployeeName
		PayrollRecordType			= CASE	WHEN Substring(ER.Field1, 100, 1) = 'A'	AND Substring(EE.Field1, 100, 1) = 'A'	AND Substring(SP.Field1, 100, 1) = 'A'	THEN 'A'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(EE.Field1, 100, 1) = 'A'	AND Substring(SP.Field1, 100, 1) = 'A'	THEN 'C'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(EE.Field1, 100, 1) = 'C'	AND Substring(SP.Field1, 100, 1) = 'C'	THEN 'C'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(EE.Field1, 100, 1) = 'A'	AND Substring(SP.Field1, 100, 1) = 'C'	THEN 'C'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(EE.Field1, 100, 1) = 'C'	AND Substring(SP.Field1, 100, 1) = 'A'	THEN 'C'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(EE.Field1, 100, 1) = ''	AND Substring(SP.Field1, 100, 1) = ''	THEN ''
											ELSE	'T'
										END
FROM	DataOutHHMILTCPayrollDetail DO
INNER JOIN	DataInGeneric ER
	ON	DO.mapJobsID				= ER.mapJobsID
	AND	DO.PayrollEmployeeID		= Substring(LTrim(ER.Field1), 1, 10)
	AND	DO.PayrollEmployeeRecInd	= ''
	AND	Substring(ER.Field1, 21, 1)	= ''
INNER JOIN	DataInGeneric EE
	ON	DO.mapJobsID				= EE.mapJobsID
	AND	DO.PayrollEmployeeID		= Substring(LTrim(EE.Field1), 1, 10)
	AND	DO.PayrollEmployeeRecInd	= ''
	AND	Substring(EE.Field1, 21, 1)	= '1'
INNER JOIN	DataInGeneric SP
	ON	DO.mapJobsID				= SP.mapJobsID
	AND	DO.PayrollEmployeeID		= Substring(LTrim(SP.Field1), 1, 10)
	AND	DO.PayrollEmployeeRecInd	= ''
	AND	Substring(SP.Field1, 21, 1)	= '3'
WHERE	DO.mapJobsID				= @intJobsID
	AND	LEFT(ER.Field1, 4)			!= 'GLTC'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Update DataOut detail data for EE records (position 21 = 1).'

UPDATE	DO
SET		--PayrollEmployeeID			= Substring(LTrim(ER.Field1), 1, 10),	-- no need to update EmployeeID with the same EmployeeID
		PayrollSpouseDrawAmt		= RIGHT(REPLICATE('0', 8), 8),			-- zeros
		PayrollEmployeeRecInd		= CASE	WHEN Substring(EE.Field1, 100, 1) = 'T'	THEN ''
											ELSE '1'
										END,								-- set to '1' to indicate existence of corresponding EE record unless EE record is a term
		PayrollEmployeeDrawAmt		= Substring(EE.Field1, 22, 11),			-- set to EmployeeDrawAmt from EE record
		PayrollSpouseEffDate		= RIGHT(REPLICATE('', 10), 10),			-- spaces
		PayrollEmployerFundAmt		= Substring(ER.Field1, 25, 8),			-- set to EmployeeDrawAmt from ER record
		--PayrollEmployeeName		= Substring(ER.Field1, 34, 45)			-- no need to update EmployeeName with the same EmployeeName
		PayrollRecordType			= CASE	WHEN Substring(ER.Field1, 100, 1) = 'A'	AND Substring(EE.Field1, 100, 1) = 'A'	THEN 'A'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(EE.Field1, 100, 1) = 'A'	THEN 'C'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(EE.Field1, 100, 1) = 'C'	THEN 'C'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(EE.Field1, 100, 1) = 'T'	THEN 'C'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(EE.Field1, 100, 1) = ''	THEN ''
											ELSE 'T'
										END
FROM	DataOutHHMILTCPayrollDetail DO
INNER JOIN	DataInGeneric ER
	ON	DO.mapJobsID				= ER.mapJobsID
	AND	DO.PayrollEmployeeID		= Substring(LTrim(ER.Field1), 1, 10)
	AND	DO.PayrollEmployeeRecInd	= ''
	AND	Substring(ER.Field1, 21, 1)	= ''
INNER JOIN	DataInGeneric EE
	ON	DO.mapJobsID				= EE.mapJobsID
	AND	DO.PayrollEmployeeID		= Substring(LTrim(EE.Field1), 1, 10)
	AND	DO.PayrollEmployeeRecInd	= ''
	AND	Substring(EE.Field1, 21, 1)	= '1'
WHERE	DO.mapJobsID				= @intJobsID
	AND	LEFT(ER.Field1, 4)			!= 'GLTC'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Update DataOut detail data for EC records (position 21 = 2).'

UPDATE	DO
SET		--PayrollEmployeeID			= Substring(LTrim(ER.Field1), 1, 10),	-- no need to update EmployeeID with the same EmployeeID
		PayrollSpouseDrawAmt		= RIGHT(REPLICATE('0', 8), 8),			-- zeros
		PayrollEmployeeRecInd		= CASE	WHEN Substring(EC.Field1, 100, 1) = 'T'	THEN ''
											ELSE '2'
										END,								-- set to '2' to indicate existence of corresponding EC record unless EC record is a term
		PayrollEmployeeDrawAmt		= RIGHT(REPLICATE('0', 11), 11),		-- zeros
		PayrollSpouseEffDate		= Substring(EC.Field1, 33, 10),			-- set to SpouseEffDate from EC record
		PayrollEmployerFundAmt		= Substring(ER.Field1, 25, 8),			-- set to EmployeeDrawAmt from ER record
		--PayrollEmployeeName		= Substring(ER.Field1, 54, 45)			-- no need to update EmployeeName with the same EmployeeName
		PayrollRecordType			= CASE	WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(EC.Field1, 100, 1) = 'T'	THEN 'C'
											ELSE 'T'
										END
FROM	DataOutHHMILTCPayrollDetail DO
INNER JOIN	DataInGeneric ER
	ON	DO.mapJobsID				= ER.mapJobsID
	AND	DO.PayrollEmployeeID		= Substring(LTrim(ER.Field1), 1, 10)
	AND	DO.PayrollEmployeeRecInd	= ''
	AND	Substring(ER.Field1, 21, 1)	= ''
INNER JOIN	DataInGeneric EC
	ON	DO.mapJobsID				= EC.mapJobsID
	AND	DO.PayrollEmployeeID		= Substring(LTrim(EC.Field1), 1, 10)
	AND	DO.PayrollEmployeeRecInd	= ''
	AND	Substring(EC.Field1, 21, 1)	= '2'
WHERE	DO.mapJobsID				= @intJobsID
	AND	LEFT(ER.Field1, 4)			!= 'GLTC'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Update DataOut detail data for SP records (position 21 = 3).'

UPDATE	DO
SET		--PayrollEmployeeID			= Substring(LTrim(ER.Field1), 1, 10),	-- no need to update EmployeeID with the same EmployeeID
		PayrollSpouseDrawAmt		= Substring(SP.Field1, 25, 8),			-- set to SpouseDrawAmt from SP record
		PayrollEmployeeRecInd		= CASE	WHEN Substring(SP.Field1, 100, 1) = 'T'	THEN ''
											ELSE '3'
										END,								-- set to '3' to indicate existence of corresponding SP record unless SP record is a term
		PayrollEmployeeDrawAmt		= RIGHT(REPLICATE('0', 11), 11),		-- zeros
		PayrollSpouseEffDate		= Substring(SP.Field1, 33, 10),			-- set to SpouseEffDate from SP record
		PayrollEmployerFundAmt		= Substring(ER.Field1, 25, 8),			-- set to EmployeeDrawAmt from ER record
		--PayrollEmployeeName		= Substring(ER.Field1, 54, 45)			-- no need to update EmployeeName with the same EmployeeName
		PayrollRecordType			= CASE	WHEN Substring(ER.Field1, 100, 1) = 'A'	AND Substring(SP.Field1, 100, 1) = 'A'	THEN 'A'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(SP.Field1, 100, 1) = 'A'	THEN 'C'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(SP.Field1, 100, 1) = 'C'	THEN 'C'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(SP.Field1, 100, 1) = 'T'	THEN 'C'
											WHEN Substring(ER.Field1, 100, 1) = ''	AND Substring(SP.Field1, 100, 1) = ''	THEN ''
											ELSE 'T'
										END
FROM	DataOutHHMILTCPayrollDetail DO
INNER JOIN	DataInGeneric ER
	ON	DO.mapJobsID				= ER.mapJobsID
	AND	DO.PayrollEmployeeID		= Substring(LTrim(ER.Field1), 1, 10)
	AND	DO.PayrollEmployeeRecInd	= ''
	AND	Substring(ER.Field1, 21, 1)	= ''
INNER JOIN	DataInGeneric SP
	ON	DO.mapJobsID				= SP.mapJobsID
	AND	DO.PayrollEmployeeID		= Substring(LTrim(SP.Field1), 1, 10)
	AND	DO.PayrollEmployeeRecInd	= ''
	AND	Substring(SP.Field1, 21, 1)	= '3'
WHERE	DO.mapJobsID				= @intJobsID
	AND	LEFT(ER.Field1, 4)			!= 'GLTC'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END



--*** Final Header Processing ***--

SET @varLogMsg = 'Update Draw Amount & Record Count in DataOut header table.'	

DECLARE	@intDrawAmtHdr		AS Int
DECLARE	@intHdrRecordCnt	AS Int

SELECT	@intDrawAmtHdr		= SUM(Cast(PayrollEmployeeDrawAmtHdr AS Int))
FROM	DataOutHHMILTCPayrollHeader
WHERE	mapJobsID			= @intJobsID

SELECT	@intHdrRecordCnt	= Count(*)
FROM	DataOutHHMILTCPayrollDetail
WHERE	mapJobsID			= @intJobsID

UPDATE	DataOutHHMILTCPayrollHeader
SET		PayrollEmployeeDrawAmtHdr	= RIGHT(REPLICATE('0', 13) + Cast(@intDrawAmtHdr AS varchar), 13),
		PayrollHdrRecordCnt			= RIGHT(REPLICATE('0', 9) + Cast(@intHdrRecordCnt AS varchar), 9)
WHERE	mapJobsID					= @intJobsID
	AND	PayrollDeliveryLayout		= 'BB'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Remove EE header record from DataOut header table.'	

DELETE	
FROM	DataOutHHMILTCPayrollHeader
WHERE	mapJobsID				= @intJobsID
	AND	PayrollDeliveryLayout	= 'CC'

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

SET @varLogMsg = 'Re-label ER header record in DataOut header table.'

UPDATE	DataOutHHMILTCPayrollHeader
SET		PayrollDeliveryLayout		= 'CC'
WHERE	mapJobsID					= @intJobsID
	AND	PayrollDeliveryLayout		= 'BB'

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
