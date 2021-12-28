CREATE PROCEDURE stage.sp_Update_Mapper_Data_GBOPHB_H01
	(
		@intEmployersID 	as int, 
		@intJobsID 			as int
	)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD for GBOP H01

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Gopala			10/13/2008

History:	Gopala			06/30/2009	Modified TD #3518
							update class change date with file load date only if class change but file class date 
							is same as campus class date


Notes:		

Sample:

exec 	sp_Update_Mapper_Data_GBOPHB_H01 119, 1236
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
	
	SET @intEmployersID 		= 119
	SET @intJobsID 				= 1236
*/

/******************************************************************
		update class change date with file load date 
		only if class change but file class date is same as 
		campus class date
		TD #3518
*******************************************************************/

UPDATE	P
SET		[ClassDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
										AND	CP.[EmployersID] 	= 	P.[EmployersID]
										AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
										AND	CP.[eeClassID]		!=	P.[eeClassID]
										AND	CP.[ClassDate]		=	P.[ClassDate]
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

	
/******************************************************************
		 update Address change date with file load date 
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
										AND	CP.[EmployersID] 	= 	P.[EmployersID]
										AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
										AND	CP.[Zip]			!=	P.[Zip]
WHERE	P.[mapJobsID] 		= @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL



IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		If the location changes then update the locationChangeDate 
		field with the file load date.
*******************************************************************/
UPDATE	P
SET		[LocationChangeDate] 	= 	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP			ON 	CP.[mapJobsID] 				= 	P.[mapJobsID]
												AND	CP.[EmployersID] 			= 	P.[EmployersID]
												AND	CP.[PersonsID] 				= 	ISNULL(P.[CampusPersonsID], 0)
												AND	CP.[EmployersLocationID]	!=	P.[EmployersLocationID]
WHERE	P.[mapJobsID] 			=	@intJobsID
AND		P.[CampusPersonsID]		IS NOT NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating ClassChangeDate with FileLoadDate'
			WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate with FileLoadDate'
			WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate with FileLoadDate'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
