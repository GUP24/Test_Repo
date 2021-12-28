CREATE PROCEDURE stage.sp_Update_Mapper_Data_SOM_H01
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

Authors	:	Thuy Bui			01/25/2006

History:	Thuy Bui			07/19/2006	TD #1516
											SOM - H01 - Interface Update - Change mapping for date fields and populate OrgFields

			Thuy Bui			07/31/2006	TD #1545
											SOM - Custom script to update OrgFields and OrgDates after H01 is loaded
										
			Richard Collins		04/12/2007	TD #2257 (BAEDI) and ITG #52315
											Updated to ensure InfoField2 is not updated in the 
											load for existing EE

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_SOM_H01 86, 836
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @imapErrorCodesID 		int
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int

DECLARE @cErrorTypeDflt			char(1)

DECLARE	@varErrorType 			as char(1)
DECLARE	@intInternalReview 		as int
DECLARE	@intExternalReview 		as int

DECLARE	@intEncounteredError	as int

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	
	SET @intEmployersID 		= 86
	SET @intJobsID 				= 838
*/

/******************************************************************
		2) After the H01 is loaded, if an employee's eePersonStatusID 
		goes from 1->14 or 3->14 then their HireDate and AdjustedHireDate 
		should be updated with the Status Eff Date in the H01. 
		If the Status Eff Date in the H01 is null then update with the file date.
*******************************************************************/
UPDATE	P
SET		[HireDate]	=	
			CASE
				WHEN ISDATE(DISOMEM.[STATUSEFFDATE]) = 1 THEN CONVERT(varchar, CAST(DISOMEM.[STATUSEFFDATE] AS datetime), 101)
				ELSE CONVERT(varchar, GETDATE(), 101)	
			END,
		[AdjustedHireDate]	=	
			CASE
				WHEN ISDATE(DISOMEM.[STATUSEFFDATE]) = 1 THEN CONVERT(varchar, CAST(DISOMEM.[STATUSEFFDATE] AS datetime), 101)
				ELSE CONVERT(varchar, GETDATE(), 101)	
			END
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]	=	P.[mapJobsID]
													AND	PC.[SSN]		=	P.[SSN]
													AND	(
															(
																PC.[eePersonStatusID] 	= 1		AND
																P.[eePersonStatusID] 	= 14
															) OR
															(
																PC.[eePersonStatusID] 	= 3		AND
																P.[eePersonStatusID] 	= 14
															)
														)
		INNER JOIN DataInStateofMichiganEM AS DISOMEM	ON	DISOMEM.[mapJobsID]		=	P.[mapJobsID]
														AND	DISOMEM.[EMPLOYEEID]	=	REPLACE(P.[SSN], '-', '')
WHERE	P.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


/******************************************************************
		HireDate 
		Date Logic for H01:
		Do not update this field except for rehires.
*******************************************************************/
UPDATE	P
SET		[HireDate]	=	CONVERT(varchar, CAST(PC.[HireDate] AS datetime), 101),
		[AdjustedHireDate]	=	CONVERT(varchar, CAST(PC.[AdjustedHireDate] AS datetime), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]	=	P.[mapJobsID]
													AND	PC.[SSN]		=	P.[SSN]
WHERE	P.[mapJobsID] = @intJobsID
AND		ISNULL(P.[ChangeFlag], '') != 'R'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		LocationChangeDate 
		When the location is updated, the location change date should 
		be populated with the file date.
*******************************************************************/
UPDATE	P
SET		[LocationChangeDate]	=	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC	ON	PC.[mapJobsID]				=	P.[mapJobsID]
										AND	PC.[SSN]					=	P.[SSN]
										AND	PC.[EmployersLocationID]	!=	P.[EmployersLocationID]
WHERE	P.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/******************************************************************
		Class Change from eeClassID 1 to eeClassID 55
		If a member currently has eeClassID = 1 and, after the H01 is loaded, 
		his/her eeClassID changes to 55, we need to update their corresponding 
		OrgField and OrgDate fields with the values in Table 1 below.  This 
		information for each product should be pulled from PendingPersCoverage 
		first.  If nothing exists in PendingPersCoverage then pull the information 
		from AppPersonCoverage.  If nothing exists in AppPersonCoverage then pull 
		the information from PersonCoverage.  If there are no coverage records in 
		all of the three coverage tables (Pending, App, PersonCoverage) then all 
		values should be set to 1 =  N/A. The value in OrgDate5 should also be erased 
		at this time.  Coverage information should be consolidated 60 days into the future.

		It is possible that different products will be found in different tables for 
		the same employee.  For example, EE Life may have a coverage pending EOI and 
		the volume, option & CoverageBeginDate will be pulled from PendingPersCoverage.  
		For that same employee the Spouse Life may not require EOI, and the volume, 
		option & CoverageBeginDate could be in AppPersonCoverage or PersonCoverage.  
		For that same employee there may not be an election for Child Life so no Child 
		Life records were found in any of the three coverage tables.  The fields relating 
		to Child Life should be set to N/A.
*******************************************************************/
UPDATE	OD
SET		[OrgDate1]	=	P.[ClassDate],
		[OrgDate5]	=	NULL
FROM	Persons50 AS P
		INNER JOIN PersonOrgDateValue50 AS OD					ON	OD.[mapJobsID]			=	P.[mapJobsID]
																AND	OD.[EmployersID]		=	P.[EmployersID]
																AND	OD.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonsCampus AS PC							ON	PC.[mapJobsID]			=	P.[mapJobsID]
																AND	PC.[EmployersID]		=	P.[EmployersID]
																AND	PC.[SSN]				=	P.[SSN]
		INNER JOIN camClasses AS C								ON	C.[EmployersID]			=	P.[EmployersID]
																AND	C.[eeClassID]			=	P.[eeClassID]
																AND	C.[EmployerKey]			=	'1'
		INNER JOIN ArchiveBAFFInEmployees AS ABI				ON	ABI.[mapJobsID]			=	P.[mapJobsID]
																AND	ABI.[SSN]				=	P.[SSN]
																AND	ABI.[ClassID]			=	'55'
WHERE	P.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4

		GOTO ERRORHANDLER
	END


UPDATE	OD
SET		[OrgDate2]	=	CP14.[CoverageBeginDate]
FROM	Persons50 AS P
		INNER JOIN PersonOrgDateValue50 AS OD					ON	OD.[mapJobsID]			=	P.[mapJobsID]
																AND	OD.[EmployersID]		=	P.[EmployersID]
																AND	OD.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonsCampus AS PC							ON	PC.[mapJobsID]			=	P.[mapJobsID]
																AND	PC.[EmployersID]		=	P.[EmployersID]
																AND	PC.[SSN]				=	P.[SSN]
		INNER JOIN ArchiveBAFFInEmployees AS ABI				ON	ABI.[mapJobsID]			=	P.[mapJobsID]
																AND	ABI.[SSN]				=	P.[SSN]
																AND	ABI.[ClassID]			=	'55'
		LEFT JOIN ConsolidatedPendingPersCoverage50 AS CP14		ON	CP14.[mapJobsID]		=	P.[mapJobsID]
																AND	CP14.[EmployersID]		=	P.[EmployersID]
																AND	CP14.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts AS PROD14						ON	PROD14.[EmployersID]	=	CP14.[EmployersID]
																AND	PROD14.[ProductsID]		=	CP14.[ProductsID]
																AND	PROD14.[EmployerKey]	=	'14'
WHERE	P.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END


UPDATE	OD
SET		[OrgDate3]	=	CP16.[CoverageBeginDate]
FROM	Persons50 AS P
		INNER JOIN PersonOrgDateValue50 AS OD					ON	OD.[mapJobsID]			=	P.[mapJobsID]
																AND	OD.[EmployersID]		=	P.[EmployersID]
																AND	OD.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonsCampus AS PC							ON	PC.[mapJobsID]			=	P.[mapJobsID]
																AND	PC.[EmployersID]		=	P.[EmployersID]
																AND	PC.[SSN]				=	P.[SSN]
		INNER JOIN ArchiveBAFFInEmployees AS ABI				ON	ABI.[mapJobsID]			=	P.[mapJobsID]
																AND	ABI.[SSN]				=	P.[SSN]
																AND	ABI.[ClassID]			=	'55'
		LEFT JOIN ConsolidatedPendingPersCoverage50 AS CP16		ON	CP16.[mapJobsID]		=	P.[mapJobsID]
																AND	CP16.[EmployersID]		=	P.[EmployersID]
																AND	CP16.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts AS PROD16						ON	PROD16.[EmployersID]	=	CP16.[EmployersID]
																AND	PROD16.[ProductsID]		=	CP16.[ProductsID]
																AND	PROD16.[EmployerKey]	=	'16'
WHERE	P.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END


UPDATE	OD
SET		[OrgDate4]	=	CP18.[CoverageBeginDate]
FROM	Persons50 AS P
		INNER JOIN PersonOrgDateValue50 AS OD					ON	OD.[mapJobsID]			=	P.[mapJobsID]
																AND	OD.[EmployersID]		=	P.[EmployersID]
																AND	OD.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonsCampus AS PC							ON	PC.[mapJobsID]			=	P.[mapJobsID]
																AND	PC.[EmployersID]		=	P.[EmployersID]
																AND	PC.[SSN]				=	P.[SSN]
		INNER JOIN ArchiveBAFFInEmployees AS ABI				ON	ABI.[mapJobsID]			=	P.[mapJobsID]
																AND	ABI.[SSN]				=	P.[SSN]
																AND	ABI.[ClassID]			=	'55'
		LEFT JOIN ConsolidatedPendingPersCoverage50 AS CP18		ON	CP18.[mapJobsID]		=	P.[mapJobsID]
																AND	CP18.[EmployersID]		=	P.[EmployersID]
																AND	CP18.[PersonsID]		=	P.[PersonsID]
		INNER JOIN camProducts AS PROD18						ON	PROD18.[EmployersID]	=	CP18.[EmployersID]
																AND	PROD18.[ProductsID]		=	CP18.[ProductsID]
																AND	PROD18.[EmployerKey]	=	'18'
WHERE	P.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END


/******************************************************************
		Class Change from eeClassID 55 to eeClassID 1
		If a member currently has eeClassID = 55 and, after the H01 is loaded, 
		his/her eeClassID changes to 1, then OrgDate5 should be updated to the 
		ClassDate, and all other fields should not be updated.
*******************************************************************/
UPDATE	OD
SET		[OrgDate1]	=	P.[ClassDate],
		[OrgDate2]	=	ODC.[OrgDate2],
		[OrgDate3]	=	ODC.[OrgDate3],
		[OrgDate4]	=	ODC.[OrgDate4],
		[OrgDate5]	=	ODC.[OrgDate5]
FROM	Persons50 AS P
		INNER JOIN PersonOrgDateValue50 AS OD		ON	OD.[mapJobsID]			=	P.[mapJobsID]
													AND	OD.[EmployersID]		=	P.[EmployersID]
													AND	OD.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	P.[mapJobsID]
													AND	PC.[EmployersID]		=	P.[EmployersID]
													AND	PC.[SSN]				=	P.[SSN]
		INNER JOIN camClasses AS C					ON	C.[EmployersID]			=	P.[EmployersID]
													AND	C.[eeClassID]			=	P.[eeClassID]
													AND	C.[EmployerKey]			=	'55'
		INNER JOIN ArchiveBAFFInEmployees AS ABI	ON	ABI.[mapJobsID]			=	P.[mapJobsID]
													AND	ABI.[SSN]				=	P.[SSN]
													AND	ABI.[ClassID]			=	'1'
		INNER JOIN PersonOrgDateValueCampus AS ODC	ON	ODC.[mapJobsID]			=	P.[mapJobsID]
													AND	ODC.[EmployersID]		=	P.[EmployersID]
													AND	ODC.[PersonsID]			=	P.[PersonsID]
WHERE	P.[mapJobsID] = @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


UPDATE	OD
SET		[OrgField1ID]	=	ODC.[OrgField1ID],
		[OrgField2ID]	=	ODC.[OrgField2ID],
		[OrgField3ID]	=	ODC.[OrgField3ID],
		[OrgField4ID]	=	ODC.[OrgField4ID],
		[OrgField5ID]	=	ODC.[OrgField5ID],
		[OrgField6ID]	=	ODC.[OrgField6ID],
		[OrgField7ID]	=	ODC.[OrgField7ID],
		[OrgField8ID]	=	ODC.[OrgField8ID],
		[OrgField9ID]	=	ODC.[OrgField9ID]
FROM	Persons50 AS P
		INNER JOIN PersonOrgValue50 AS OD			ON	OD.[mapJobsID]			=	P.[mapJobsID]
													AND	OD.[EmployersID]		=	P.[EmployersID]
													AND	OD.[PersonsID]			=	P.[PersonsID]
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	P.[mapJobsID]
													AND	PC.[EmployersID]		=	P.[EmployersID]
													AND	PC.[SSN]				=	P.[SSN]
		INNER JOIN PersonOrgValueCampus AS ODC		ON	ODC.[mapJobsID]			=	P.[mapJobsID]
													AND	ODC.[EmployersID]		=	P.[EmployersID]
													AND	ODC.[PersonsID]			=	P.[PersonsID]
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID] IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END


/******************************************************************
		NEW LOGIC FOR INFOFIELD2
		TD #2257
*******************************************************************/

UPDATE	PIV50
SET		[InfoField2]	=	PIV.[InfoField2]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS PC				ON	PC.[mapJobsID]			=	P.[mapJobsID]
													AND	PC.[SSN]				=	P.[SSN]
		INNER JOIN PersonInfoValue50 AS PIV50		ON	PIV50.[mapJobsID]		=	P.[mapJobsID]
													AND	PIV50.[CampusPersonsID]	=	PC.[PersonsID]
		INNER JOIN PersonInfoValueCampus AS PIV		ON	PIV.[mapJobsID]			=	P.[mapJobsID]
													AND	PIV.[PersonsID]			=	PIV50.[CampusPersonsID]												
WHERE	P.[mapJobsID] = @intJobsID
AND		ISNULL(PIV50.[InfoField2],'') != ISNULL(PIV.[InfoField2],'')
AND		PIV.[InfoField2] IS NOT NULL



RETURN


ERRORHANDLER:
	DROP TABLE #tError


	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 	THEN 'Error There was a Problem Updating dates for eePersonStatusID change.'
			WHEN 2 	THEN 'Error There was a Problem Updating HireDate.'
			WHEN 3 	THEN 'Error There was a Problem Updating LocationChangeDate.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
