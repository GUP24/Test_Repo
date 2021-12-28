create procedure stage.sp_br_VWB_DateLogic_CCP
								(
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will execute VWB CCP Date Logic

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		12/26/2006

History:	
			
Notes:		

Sample:


	DECLARE @intJobsID				int

	
	SET 	@intJobsID 			= xxx

	EXEC sp_br_VWB_DateLogic_CCP		@intJobsID
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(255)

DECLARE @varLog					varchar(255)
DECLARE @intLogLoadID			int

/*

	
	DECLARE @intJobsID				int
	
	SET 	@intJobsID 				= xxx
	
*/

SET NOCOUNT ON
			

/*************************************************************************
	Get current Load Log ID for this job
*************************************************************************/
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT
										
						
UPDATE 	DI
SET		EffectiveDate =  Convert(varchar,dbo.mapGetFirstOfTheMonthFollowingDate(EffectiveDate),101)
FROM	DataInVWBLife70 DI
WHERE	mapJobsID = @intJobsID
AND		ISNULL(DI.[TransactionType],'') = 'A'

	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END


RETURN 


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Executing ' + @varSPName
			WHEN 2 THEN 'Error There was a problem at the conclusion of this stored procedure'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
