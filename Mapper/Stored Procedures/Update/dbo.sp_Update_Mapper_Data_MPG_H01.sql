CREATE PROCEDURE stage.sp_Update_Mapper_Data_MPG_H01
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS

/******************************************************************
Purpose :	This Proc will execute custom inbound logic for the MPG H01 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Anthony Bowman		10/05/2009	Created	TD#3615 (BAEDI)

			

History:	

Notes:		

Sample:

EXEC 	sp_Update_Mapper_Data_Euro_H01 135, 1345
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @varStoredProc	varchar(200)

DECLARE	@intTotalEmp	int
DECLARE	@intTotalTrmEmp	int

DECLARE @varMaxTermPct	varchar(255)

DECLARE @varLogMsg		varchar(200)

DECLARE	@intLogLoadID	int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 135
	SET @intJobsID 				= 1345
*/


SET @varStoredProc = 'sp_Update_Mapper_Data_Euro_H01'


-- Get Latest LoadLogID
EXEC sp_dp_GetCurrentLoadLogID  @intJobsID, @intLogLoadID OUTPUT


/******************************************************************
		The ClassDate shall be set to the hire date 
		for all new hires on the H01.
*******************************************************************/
UPDATE	P
SET		[ClassDate] 	= 	P.[HireDate]
FROM	Persons50 AS P
		LEFT JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
												AND	CP.[EmployersID] 		= 	P.[EmployersID]
												AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]			=	P.[mapJobsID]
												AND	AE.[SSN]				=	P.[SSN]
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		P.[CampusPersonsID]				IS NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 12

		GOTO ERRORHANDLER
	END	
	
/******************************************************************
		If the ClassDate is not on the file and there is a class change
		then update the ClassDate field with the FileLoadDate.
*******************************************************************/
UPDATE	P
SET		[ClassDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 				= 	P.[mapJobsID]
												AND	CP.[EmployersID]			= 	P.[EmployersID]
												AND	CP.[PersonsID] 				= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[eeClassID] 				!=	P.[eeClassID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]				=	P.[mapJobsID]
												AND	AE.[SSN]					=	P.[SSN]
												--AND	AE.[ClassDate] 				IS	NULL  (Removed per TD#2856)
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END

/******************************************************************
		If the LocationChangeDate is not on the file and there is a location change
		then update the LocationChangeDate field with the FileLoadDate.
*******************************************************************/
UPDATE	P
SET		[LocationChangeDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
												AND	CP.[EmployersID] 		= 	P.[EmployersID]
												AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[EmployersLocationID] 	!=	P.[EmployersLocationID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]			=	P.[mapJobsID]
												AND	AE.[SSN]				=	P.[SSN]
												--AND	AE.[LocationChangeDate]	IS NULL  (Removed per TD#2856)
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		P.[CampusPersonsID]				IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END	
	
/******************************************************************
		If the AddressChangeDate is not on the file and there is an address change
		then update the AddressChangeDate field with the FileLoadDate.
*******************************************************************/
	UPDATE	P
	SET		[AddressChangeDate] 	= 	CONVERT(varchar, GETDATE(), 101)
	FROM	Persons50 AS P
			INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
													AND	CP.[EmployersID] 		= 	P.[EmployersID]
													AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
													AND	((CP.[Address] != P.[Address]) OR (CP.[Address2] != P.[Address2]) OR (CP.[City] != P.[City]) OR (CP.[State] != P.[State]) OR (CP.[Zip] != P.[Zip]))
													
			INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]			=	P.[mapJobsID]
													AND	AE.[SSN]			=	P.[SSN]
													--AND	AE.[AddressChangeDate]	IS NULL  (Removed per TD#2856)
	WHERE	P.[mapJobsID] 					=	@intJobsID
	AND		P.[CampusPersonsID]				IS NOT NULL
	
	
	IF @@ERROR != 0 
		BEGIN
			SET @intError = 3
	
			GOTO ERRORHANDLER
	END	
	




RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the ERROR Message in the var
	SELECT @varMessage = 
		CASE 
			WHEN @intError = 99 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@@ERROR as varchar)
		END

	--This will Raise the ERROR with the SP Name :: ERROR Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
