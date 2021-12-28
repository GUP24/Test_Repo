CREATE PROCEDURE stage.sp_Update_Mapper_Data_Precept_Digital_Insights
	(
		@intEmployersID as int, 
		@intJobsID 		as int
	)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			12/13/2005

History:	Thuy Bui			06/20/2006	TD #1441
											Precept Digital Insights H01 - Address Change Logic Update

Notes:		

Sample:

exec 		sp_Update_Mapper_Data_Precept_Digital_Insights 54, 210
*******************************************************************/

SET NOCOUNT ON

DECLARE @intMapErrorCodesID 		int
DECLARE	@intReturn					int
DECLARE @chrErrorTypeDefault		char(1)
DECLARE @varSelect 					varchar(8000)
DECLARE @vcMsg 						varchar(1000)
DECLARE @iErrNo 					int
DECLARE @intInternalReviewDefault	int
DECLARE @intExternalReviewDefault	int
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 54
	SET @intJobsID 				= 210
*/

/******************************************************************
		Address Change Logic
		- If the AddressChangeDate is not on the file and there are 
		address changes, then update the AddressChangeDate field with 
		the file load date.
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] = CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN ArchiveBAFFInEmployees 	AS ABI 	ON	ABI.[mapJobsID]		=	P.[mapJobsID]
													AND	ABI.[SSN]			=	P.[SSN]
													AND	ABI.[AddressChangeDate]	IS NULL
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS NOT NULL	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END

	
/******************************************************************
		If the LocationChangeDate is not on the file and there are 
		location changes, then update the LocationChangeDate field 
		with the file load date.
*******************************************************************/
UPDATE	P
SET		[LocationChangeDate] = CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN ArchiveBAFFInEmployees 	AS ABI 	ON	ABI.[mapJobsID]		=	P.[mapJobsID]
													AND	ABI.[SSN]			=	P.[SSN]
													AND	ABI.[LocationChangeDate]	IS NULL
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS NOT NULL	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/******************************************************************
		If the person is a new hire, then set AddressChangeDate and 
		LocationChangeDate to Hire Date.
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= P.[HireDate],
		[LocationChangeDate] 	= P.[HireDate]
FROM	Persons50 AS P
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS  NULL	


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate!'
			WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate!'
			WHEN 4 THEN 'Error There was a Problem Updating AddressChangeDate & LocationChangeDate!'
			ELSE 'Encountered an unknown problem.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
