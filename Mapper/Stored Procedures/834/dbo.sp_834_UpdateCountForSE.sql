CREATE PROCEDURE [Stage].[sp_834_UpdateCountForSE]
								(
								@intEmployersID as int, 
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Thuy Bui					06/21/2004	Modified
													Added FAST_FORWARD to cursor creation

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intSegmentCount	int
DECLARE @numStRecordID numeric



DECLARE Csr CURSOR FAST_FORWARD FOR

SELECT 	RecordID
FROM    DataOut834ST
WHERE   mapJobsID = @intJobsID
ORDER BY
		RecordID

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @numStRecordID

WHILE (@@fetch_status <> -1)
BEGIN
    IF (@@FETCH_STATUS <> -2)

    BEGIN
		EXEC @intSegmentCount = sp_834_GetSegmentCountForSE @intEmployersID, 
															@intJobsID, 
															@numStRecordID
		
		UPDATE	DataOut834SE
		SET		SE01_Number_Of_Inc_Segs = @intSegmentCount
		WHERE	mapJobsID = @intJobsID
		AND		STRecordID = @numStRecordID
    END

    FETCH NEXT FROM Csr INTO @numStRecordID
END

CLOSE Csr

DEALLOCATE Csr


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
GO
Exec DBA.StagetoDBO
GO