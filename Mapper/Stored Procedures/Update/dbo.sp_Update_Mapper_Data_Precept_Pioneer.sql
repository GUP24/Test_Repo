CREATE PROCEDURE stage.sp_Update_Mapper_Data_Precept_Pioneer
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD for Precept Pioneer

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala				10/9/2006

			Bobby Viall			06/25/2007
				TD #2351		For Updates:  If email is present in the file, then update campus with email address.
								If email is not present in the H01, Campus will not update to a Null value.
								
			Richard W Collins	Corrected bug in update email							

History:	

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Precept_Pioneer 52, 465
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intmapErrorCodesID		int
DECLARE @cErrorTypeDflt			char(1)
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int
/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 52
	SET @intJobsID 				= 465
*/

/******************************************************************
		If the AddressChangeDate is not on the file and there are no address changes
		then do not update the AddressChangeDate field.
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= 	CP.[AddressChangeDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			
			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
			AND	CP.[EmployersID] 	= 	P.[EmployersID]
			AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
			AND	CP.[Zip]			=	P.[Zip]
		INNER JOIN ArchiveBAFFInEmployees AS AE	
			ON	AE.[mapJobsID]		=	P.[mapJobsID]
			AND	AE.[SSN]			=	P.[SSN]
			AND	AE.[AddressChangeDate] IS NULL
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END

	
/******************************************************************
		If the AddressChangeDate is not on the file and there are address changes, 
		then update the AddressChangeDate field with the file load date.
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			
			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
			AND	CP.[EmployersID] 	= 	P.[EmployersID]
			AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
			AND	CP.[Zip]			!=	P.[Zip]
		INNER JOIN ArchiveBAFFInEmployees AS AE	
			ON	AE.[mapJobsID]		=	P.[mapJobsID]
			AND	AE.[SSN]			=	P.[SSN]
			AND	AE.[AddressChangeDate] IS NULL
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END


/******************************************************************
		If the AddressChangeDate is on file and there are no address changes, 
		then do not update the AddressChangeDate field. 		
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= 	CP.[AddressChangeDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			
			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
			AND	CP.[EmployersID] 	= 	P.[EmployersID]
			AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
			AND	CP.[Zip]			=	P.[Zip]
		INNER JOIN ArchiveBAFFInEmployees AS AE	
			ON	AE.[mapJobsID]		=	P.[mapJobsID]
			AND	AE.[SSN]			=	P.[SSN]
			AND	AE.[AddressChangeDate] 	IS	NOT NULL
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END


/******************************************************************
		If the AddressChangeDate is  on the file and there are address changes, 
		then update the AddressChangeDate field with the AddressChangeDate.
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= 	AE.[AddressChangeDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			
			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
			AND	CP.[EmployersID] 	= 	P.[EmployersID]
			AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
			AND	CP.[Zip]			!=	P.[Zip]
		INNER JOIN ArchiveBAFFInEmployees AS AE	
			ON	AE.[mapJobsID]		=	P.[mapJobsID]
			AND	AE.[SSN]			=	P.[SSN]
			AND	AE.[AddressChangeDate] IS NOT NULL
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END



/******************************************************************
		If an AddressChangeDate and the person is a new hire, then set AddressChangeDate 
		and LocationChangeDate to Hire Date.
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= 	P.[HireDate],
		[LocationChangeDate] 	= 	P.[HireDate]
FROM	Persons50 AS P
		INNER JOIN ArchiveBAFFInEmployees 	AS AE 	
			ON	AE.[mapJobsID]			=	P.[mapJobsID]
			AND	AE.[SSN]				=	P.[SSN]
			AND	AE.[AddressChangeDate]	IS NULL
			AND	AE.[LocationChangeDate]	IS NULL
		INNER JOIN PersonsCampus	AS PC	
			ON 	PC.[mapJobsID]			= 	P.[mapJobsID]
			AND PC.[PersonsID]			= 	P.[CampusPersonsID]
			AND PC.[SSN]				= 	P.[SSN]
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END
	
	
	
/******************************************************************
	TD #2351
		Email required for all Insert records.  
		Change records will only update Campus if there is value on the H01.  
		NULL values should not update Campus.
		
		For Updates: If email is present in the file, then update campus with email address.
			If email is not present in the H01, Campus will not update to a Null value.
*******************************************************************/

UPDATE	P
SET		[Email] = PC.[Email]
FROM	Persons50 AS P
		INNER JOIN ArchiveBAFFInEmployees 	AS AE 	
			ON	AE.[mapJobsID]			=	P.[mapJobsID]
			AND	AE.[SSN]				=	P.[SSN]
			AND	AE.[Email]	IS NULL
		INNER JOIN PersonsCampus AS PC	
			ON 	P.[mapJobsID] 	= 	PC.[mapJobsID]
			AND	P.[SSN] 		= 	PC.[SSN]
			AND	PC.[Email] IS NOT NULL
WHERE	P.[mapJobsID] 	= @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END


	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating AddressChangeDate with Campus AddressChangeDate'
			WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate with FileLoadDate'
			WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate with Campus LocationChangeDate'
			WHEN 4 THEN 'Error There was a Problem Updating LocationChangeDate with FileLoadDate'
			WHEN 5 THEN 'Error There was a Problem Updating LocationChangeDate And AddressChangeDate with HireDate'
			WHEN 6 THEN 'Error There was a Problem Updating Persons50.Email with PersonsCampus.Email'			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
