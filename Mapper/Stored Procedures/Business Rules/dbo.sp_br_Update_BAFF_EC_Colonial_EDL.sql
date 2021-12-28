create procedure stage.sp_br_Update_BAFF_EC_Colonial_EDL
								(
								@intEmployersID	as int, 
								@intJobsID 		as int,
								@intRecordID	as int,
								@intReturnCode	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@varErrorSPName		varchar(100)

--IF	@intReturnCode IS NULL
	

/*	
Returns :   1 - SU 		- Record was Sync'd - Update Required
			2 - SN 		- Record was Sync'd - No Action Required
			3 - SIMC 	- SSN was in Multiple Companies with different BCN
			4 - NPROD 	- No Product for the selcted Employee
			5 - NOSSN	- No SSN in Campus for that Employer Group
			6 - OOO		- Current Option is Opt Out, and there is more than 1 Non-OptOut Option
*/	
	
IF @intReturnCode IN (1,2)
	BEGIN

		--Update the TAble with a SU or SN for the Action Flag in the BAFFInEC Table
		UPDATE	EC
		SET		ActionFlag = 'S'
		FROM	BAFFInEmployeeCoverage EC
		WHERE	RecordID = @intRecordID
		
	END
IF	@intReturnCode IN (3,4,5,6,7)
	BEGIN
		UPDATE	EC
		SET		ErrorFlag = 1
		FROM	BAFFInEmployeeCoverage EC
		WHERE	RecordID = @intRecordID
		
		--Error The Record, and Add the item to the Error's Table
		IF	@intReturnCode = 3
			SET	@varErrorSPName = 'sp_ec_Colonial_SIMC'
		IF	@intReturnCode = 4
			SET	@varErrorSPName = 'sp_ec_Colonial_NPROD'
		IF	@intReturnCode = 5
			SET	@varErrorSPName = 'sp_ec_Colonial_NOSSN'
		IF	@intReturnCode = 6
			SET	@varErrorSPName = 'sp_ec_Colonial_OOO'
		IF	@intReturnCode = 7
			SET	@varErrorSPName = 'sp_ec_Colonial_DPBCN'
			
		
		EXEC [sp_map_InsertError]	@intJobsID,
									@varErrorSPName,
									@intRecordID,
									'ProductsID',
									'BAFFInEmployeeCoverage'
		
	END


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
