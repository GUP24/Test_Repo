CREATE PROCEDURE stage.sp_Update_Mapper_Data_Precept_Metagenics
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD for Precept Crane

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		11/29/2007		TD #2668 (BAEDI) and ITG #69392
			Eric Vaughn				02/14/2008		(TD #2866) Added logic to set ClassDate=File Load Date when ClassID changes and ClassDate is  not on file
									Added logic to set ClassDate=HireDate for New Hires
									Added logic to only update Email field for New Hires
			Gopala					05/19/2008		TD #3000
									Corrected Class Change Date update logic.
									
History:	

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Precept_Metagenics 112, 1151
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
	SET @intEmployersID 		= 112
	SET @intJobsID 				= 1151
*/

	
/******************************************************************
		If the AddressChangeDate is not on the file and there are address changes
		then update the AddressChangeDate field to the FileLoadDate.
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[EmployersID]
												AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[Zip]			!=	P.[Zip]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]		=	P.[mapJobsID]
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
		If the AddressChangeDate is on the file and there are no address changes
		then do not update the AddressChangeDate field.
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= 	CP.[AddressChangeDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[EmployersID]
												AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[Zip]			=	P.[Zip]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]		=	P.[mapJobsID]
												AND	AE.[SSN]			=	P.[SSN]
												AND	AE.[AddressChangeDate] IS NOT NULL
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		If the LocationChangeDate is not on the file and there are no location changes
		then do not update the LocationChangeDate field.
*******************************************************************/

UPDATE	P
SET		[LocationChangeDate] 	= 	CP.[LocationChangeDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 				= 	P.[mapJobsID]
												AND	CP.[EmployersID]			= 	P.[EmployersID]
												AND	CP.[PersonsID] 				= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[EmployersLocationID]	=	P.[EmployersLocationID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]				=	P.[mapJobsID]
												AND	AE.[SSN]					=	P.[SSN]
												AND	AE.[LocationChangeDate] 	IS	NULL
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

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
												AND	CP.[EmployersLocationID] !=	P.[EmployersLocationID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]			=	P.[mapJobsID]
												AND	AE.[SSN]				=	P.[SSN]
												AND	AE.[LocationChangeDate]	IS NULL
WHERE	P.[mapJobsID] 					=	@intJobsID
AND		P.[CampusPersonsID]				IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END	


/******************************************************************
		If the AddressChangeDate and LocationChangeDate are not on the file and 
		this is a new hire then set both to HireDate
*******************************************************************/
UPDATE	P
SET		[LocationChangeDate] 	= 	P.[HireDate],
		[AddressChangeDate]		=	P.[HireDate]
FROM	Persons50 AS P
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]				=	P.[mapJobsID]
												AND	AE.[SSN]					=	P.[SSN]
												AND	(
														AE.[AddressChangeDate] 	IS NULL AND
														AE.[LocationChangeDate] IS NULL
													)
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END		


/******************************************************************
		ClassDate should be populated with File Creation Date
		when the ClassId changes .
		
		TD #3000
		If the ClassDate is not on the file and there is a class change, 
		then update the ClassDate field with the file load date.
*******************************************************************/

UPDATE	P
SET		[ClassDate]		= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID]		= 	P.[mapJobsID]
										AND	CP.[EmployersID] 	= 	P.[EmployersID]
										AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
										AND	CP.[eeClassID]		!=	P.[eeClassID]
		INNER JOIN ArchiveBAFFInEmployees AS AE	ON	AE.[mapJobsID]				=	P.[mapJobsID]
												AND	AE.[SSN]					=	P.[SSN]
												AND AE.[ClassDate]				IS NULL
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END		
	

/******************************************************************
		For all New Hires, populate the ClassDate with the HireDate
*******************************************************************/

UPDATE	P
SET		[ClassDate]		= 	P.[HireDate]
FROM	Persons50 AS P
		LEFT JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID]		= 	P.[mapJobsID]
										AND	CP.[EmployersID] 	= 	P.[EmployersID]
										AND	CP.[PersonsID] 		= 	P.[CampusPersonsID]
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		CP.[PersonsID]		IS NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END			




/******************************************************************
		Email should NOT be updated in Campus if a value
		for that field already exists.
*******************************************************************/

UPDATE	P
SET		[Email]		=	CP.[Email]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID]		= 	P.[mapJobsID]
										AND	CP.[EmployersID] 	= 	P.[EmployersID]
										AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NOT NULL
AND		CP.[Email]			IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
	
	

/******************************************************************
		ClassChangeDate should NOT be updated in Campus unless the 
		value in the ClassId changes .
*******************************************************************/
/*
UPDATE	P
SET		[ClassDate]		=	CP.[ClassDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID]		= 	P.[mapJobsID]
										AND	CP.[EmployersID] 	= 	P.[EmployersID]
										AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
										AND	CP.[eeClassID]		=	P.[eeClassID]
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NOT NULL
AND		ISNULL(P.[ChangeFlag], '') != 'R'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END
*/

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating AddressChangeDate with FileLoadDate'
			WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate with Campus AddressChangeDate'
			WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate with Campus LocationChangeDate'
			WHEN 4 THEN 'Error There was a Problem Updating LocationChangeDate with FileLoadDate'
			WHEN 5 THEN 'Error There was a Problem Updating LocationChangeDate And AddressChangeDate with HireDate'
			WHEN 6 THEN 'Error There was a Problem Updating ClassDate with FileLoadDate'
			WHEN 7 THEN 'Error There was a Problem Updating ClassDate with HireDate'
			
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
