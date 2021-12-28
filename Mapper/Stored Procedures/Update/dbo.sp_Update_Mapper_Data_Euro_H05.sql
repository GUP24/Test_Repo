CREATE PROCEDURE stage.sp_Update_Mapper_Data_Euro_H05
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS

/******************************************************************
Purpose :	This Proc will execute custom inbound logic for the Euro H05 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins	01/09/2008	Created	TD#2793 (BAEDI) and ITG #70869

			Eric Vaughn			02/08/2008	(TD# 2856) Added logic to set ClassDate=File Load Date when Class Changes and ClassDate is null
											Added logic to set ClassDate=HireDate for New Hires
											Added logic to set LocationChangeDate=File Load Date when Location Changes and LocationChangeDate is null
											Added logic to set AddressChangeDate=File Load Date when Zip Changes and AddressChangeDate is null
								02/11/2008	(TD# 2856) Updated logic to set ClassDate, LocationChangeDate and AddressChangeDate to File Load Date even if a date is provided on the file
								
			Richard W Collins	04/17/2008	TD #2954 (BAEDI) and ITG #77595
											Do not process EE With OrgField5 BAFF Code = '3BOS'
											
			Gopala				07/21/2008	Corrected a JOIN using duplicate aliases POV
			
			Richard W Collins	10/03/2008	TD #3128 (BAEDI) and ITG #91060
											Modified locations to update per TD 
											
			Richard W Collins	12/11/2008	TD #3302 (BAEDI) and ITG #95144
											Modified locations to update per TD 
										
					
					

History:	

Notes:		

Sample:

EXEC 	sp_Update_Mapper_Data_Euro_H05 95, 938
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
	
	SET @intEmployersID 		= 95
	SET @intJobsID 				= 938
*/


SET @varStoredProc = 'sp_Update_Mapper_Data_Euro_H05'


-- Get Latest LoadLogID
EXEC sp_dp_GetCurrentLoadLogID  @intJobsID, @intLogLoadID OUTPUT

/******************************************************************
		Mark all Magnet Locations
******************************************************************/
SET @varLogMsg = 'Mark Magnet locations as Processed - Persons'

UPDATE	P
SET		[ChangeFlag] = 'P'
FROM	Persons50 P
		INNER JOIN PersonOrgValue50 POV
			ON	POV.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 COrg5
			ON	POV.[OrgField5ID] = COrg5.[OrgFieldID]
WHERE	P.[mapJobsID] = @intJobsID		
-- TD #2954
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC')
-- TD #3128
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC','3BOS')
-- TD #3302
--AND		COrg5.[EmployerKey] IN ('3BOS')
AND		COrg5.[EmployerKey] IN ('3BOS', '3NJ')

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'Mark Magnet locations as Processed - PersonAdditionalInfo'

UPDATE	PAI
SET		[ChangeFlag] = 'P'
FROM	PersonAdditionalInfo50 PAI
		INNER JOIN Persons50 P
			ON	P.[PersonsID] = PAI.[PersonsID]
		INNER JOIN PersonOrgValue50 POV
			ON	POV.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 COrg5
			ON	POV.[OrgField5ID] = COrg5.[OrgFieldID]
WHERE	P.[mapJobsID] = @intJobsID		
-- TD #2954
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC')
-- TD #3128
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC','3BOS')
-- TD #3302
--AND		COrg5.[EmployerKey] IN ('3BOS')
AND		COrg5.[EmployerKey] IN ('3BOS', '3NJ')

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'Mark Magnet locations as Processed - PersonInfoValue'

UPDATE	PIV
SET		[ChangeFlag] = 'P'
FROM	PersonInfoValue50 PIV
		INNER JOIN Persons50 P
			ON	P.[PersonsID] = PIV.[PersonsID]
		INNER JOIN PersonOrgValue50 POV
			ON	POV.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 COrg5
			ON	POV.[OrgField5ID] = COrg5.[OrgFieldID]
WHERE	P.[mapJobsID] = @intJobsID		
-- TD #2954
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC')
-- TD #3128
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC','3BOS')
-- TD #3302
--AND		COrg5.[EmployerKey] IN ('3BOS')
AND		COrg5.[EmployerKey] IN ('3BOS', '3NJ')

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'Mark Magnet locations as Processed - PersonOrgDateValue'

UPDATE	POD
SET		[ChangeFlag] = 'P'
FROM	PersonOrgDateValue50 POD
		INNER JOIN Persons50 P
			ON	P.[PersonsID] = POD.[PersonsID]
		INNER JOIN PersonOrgValue50 POV
			ON	POV.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 COrg5
			ON	POV.[OrgField5ID] = COrg5.[OrgFieldID]
WHERE	P.[mapJobsID] = @intJobsID		
-- TD #2954
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC')
-- TD #3128
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC','3BOS')
-- TD #3302
--AND		COrg5.[EmployerKey] IN ('3BOS')
AND		COrg5.[EmployerKey] IN ('3BOS', '3NJ')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'Mark Magnet locations as Processed - PersonOrgValue'

UPDATE	POD
SET		[ChangeFlag] = 'P'
FROM	PersonOrgValue50 POD
		INNER JOIN Persons50 P
			ON	P.[PersonsID] = POD.[PersonsID]
		INNER JOIN PersonOrgValue50 POV
			ON	POV.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 COrg5
			ON	POV.[OrgField5ID] = COrg5.[OrgFieldID]
WHERE	P.[mapJobsID] = @intJobsID		
-- TD #2954
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC')
-- TD #3128
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC','3BOS')
-- TD #3302
--AND		COrg5.[EmployerKey] IN ('3BOS')
AND		COrg5.[EmployerKey] IN ('3BOS', '3NJ')

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'Mark Magnet locations as Processed - PersonSalaryIllustration'

UPDATE	PSI
SET		[ChangeFlag] = 'P'
FROM	PersonSalaryIllustration50 PSI
		INNER JOIN Persons50 P
			ON	P.[PersonsID] = PSI.[PersonsID]
		INNER JOIN PersonOrgValue50 POV
			ON	POV.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 COrg5
			ON	POV.[OrgField5ID] = COrg5.[OrgFieldID]
WHERE	P.[mapJobsID] = @intJobsID		
-- TD #2954
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC')
-- TD #3128
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC','3BOS')
-- TD #3302
--AND		COrg5.[EmployerKey] IN ('3BOS')
AND		COrg5.[EmployerKey] IN ('3BOS', '3NJ')

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR



SET @varLogMsg = 'Mark Magnet locations as Processed - PersonSalaryValue'

UPDATE	PSV
SET		[ChangeFlag] = 'P'
FROM	PersonSalaryValue50 PSV
		INNER JOIN Persons50 P
			ON	P.[PersonsID] = PSV.[PersonsID]
		INNER JOIN PersonOrgValue50 POV
			ON	POV.[PersonsID] = P.[PersonsID]
		INNER JOIN camOrgFieldsValues31 COrg5
			ON	POV.[OrgField5ID] = COrg5.[OrgFieldID]
WHERE	P.[mapJobsID] = @intJobsID		
-- TD #2954
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC')
-- TD #3128
--AND		COrg5.[EmployerKey] IN ('4CHI','4COR','4DC','4PIT','4SF','4NY','3WB','3WC','3BOS')
-- TD #3302
--AND		COrg5.[EmployerKey] IN ('3BOS')
AND		COrg5.[EmployerKey] IN ('3BOS', '3NJ')

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR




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
