create procedure stage.sp_br_ResetJob
								(
								@intJobsID 			as int,
								@varSQLAND			as varchar(5000) = '',
								@intPrintSQLOnly 	as int = 0
								)


AS


/******************************************************************
Purpose :	This Proc will reset Production Job Steps - Should only be run in Production

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		04/03/2006

History:	Richard W Collins		04/03/2006		TD #xxx (BAEDI)
			
			
Notes:		

Sample:

	DECLARE @intJobsID					int
	DECLARE @varSQLAND	varchar(5000)
	
	SET 	@intJobsID 				= xx
	SET 	@varSQLAND 		= ' AND xxxx '
	
	EXEC sp_br_ResetJob		@intJobsID, @varSQLAND
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)

DECLARE @varLSPrefix			varchar(500)
DECLARE	@varStaticFileName		varchar(255)
DECLARE	@varStaticErrorFileName	varchar(255)
DECLARE	@varSPName				varchar(255)

DECLARE @varSQL					varchar(8000)

/*

	DECLARE @intJobsID					int
	DECLARE @varSQLAND 					varchar(5000)

	SET 	@intJobsID 				= xx
	SET 	@varSQLAND 	= ''

	
*/

SET NOCOUNT ON
			
										
/*************************************************************************
	Activate PO Steps which may be turned off - Use WebActive + any other condition passed in
	via the @varSQLAND
*************************************************************************/

SET @varSQL = '
UPDATE	mpo
SET		[ActiveProcess] = mpo.[WebActive]
FROM	mapProcessOrder mpo
WHERE	mpo.[mapJobsID] = ' + cast(@intJobsID as varchar) + ' ' + @varSQLAND

IF(@intPrintSQLOnly = 0)
	EXEC (@varSQL)
ELSE
	PRINT (@varSQL)
	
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
			WHEN 1 THEN 'Error There was a Problem Updating the PO Steps'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
