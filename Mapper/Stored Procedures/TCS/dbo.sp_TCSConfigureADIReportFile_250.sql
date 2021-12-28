Create Procedure stage.sp_TCSConfigureADIReportFile_250  
/*                                                                                                                                      
Purpose:  This Proc will configure the File Creator Settings for the ADI Report File. 
Returns:  None                                                                                                                                      
Authors:  Séamus Cunningham 2020-10-29                                                                                                                                   
History:                                                                                
Notes:                                                                                                                                      
                                                                                                                                      
DECLARE @intJobsID int                                                                                                                                      
DECLARE @intEmployersID int                                                                                                                                      
                                                                                                                                      
SET @intJobsID = 7395                                                                                                                                      
SET @intEmployersID = 60000                                                                                                                                      
*/                                                                                                                                  
                                                                                                                                  
(                                                                                                                                      
 @intJobsID as int,                                                                                                                                      
 @intEmployersID as int                                                                                                                                      
)                   
As Begin                               
                       
                                                               
BEGIN TRY   

	DECLARE @TCSAuditLogID VARCHAR(50)

	DECLARE @TCSCustomerNumber VARCHAR(20) 
	DECLARE @TCSCustomerName VARCHAR(100) 
	DECLARE @TCSVersionNumber VARCHAR(15) 

	DECLARE @FileName VARCHAR(500)  
	DECLARE @ADI_FileFormatID int 
	DECLARE @ADI_FTPID int 
	DECLARE @ADI_MessageID VARCHAR(15)

	DECLARE @intError int
	DECLARE @varMessage VARCHAR(255) 
	DECLARE @varSPName VARCHAR(255) 
	DECLARE @varStoredProc varchar(200)
	DECLARE @varLogMsg varchar(200)
	DECLARE @intLogLoadID as int

	Set @varStoredProc = Object_name(@@Procid)

	/* ************************************* */
	/* Get Registry Values					 */
	/* ************************************* */
	DECLARE @vcRegValue VARCHAR(255)      

	EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'TCSAuditLogID', @vcRegValue OUTPUT 
	SET  @TCSAuditLogID = @vcRegValue 

	EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ADI_FileFormatID', @vcRegValue OUTPUT 
	SET  @ADI_FileFormatID = @vcRegValue    

	EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'ADI_FTPID', @vcRegValue OUTPUT 
	SET  @ADI_FTPID = @vcRegValue 

	EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'CurrentJobRunLogID', @vcRegValue OUTPUT 
	SET  @intLogLoadID = @vcRegValue

	Select @ADI_MessageID = Ltrim(Rtrim(ISNULL(MessageID,''))) from DataIOTCSValidationHeader_250
	where mapJobId = @intJobsID

	SELECT 
		@TCSCustomerNumber = ISNULL(TCSCustomerNumber,''),
		@TCSCustomerName = ISNULL(LEFT(REPLACE(TCSCustomerName,' ',''),5),''),
		@TCSVersionNumber = Ltrim(Rtrim(ISNULL(TCSVersionNumber,'')))
	FROM 
		mapTCSAuditLog WHERE mapAuditLogID= @TCSAuditLogID

	Set @varLogMsg = 'Report File Settings'  + 
	'Version: ' + @TCSVersionNumber +  
	'MessageID: ' + ISNULL(@ADI_MessageID,'')

	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

	/* ************************************* */
	/* SET ADI Report - FILE CREATOR FIELDS  */
	/* ************************************* */
	if 
	(@TCSVersionNumber Like '%17V0001-ADI' and ISNULL(@ADI_MessageID,'') <> '') /* Standard files */
	or
	(@TCSVersionNumber Like '%17V0001-LMRA' and ISNULL(@ADI_MessageID,'') <> '') /* All LIMRA files */
	or
	(@TCSVersionNumber Like '%17V0001-VER1' and ISNULL(@ADI_MessageID,'') <> '') /* Service Indicator VB */
	or
	(@TCSVersionNumber Like '%17V0001-HRC' and ISNULL(@ADI_MessageID,'') <> '') /* HR Connect files */
	begin     
	
		SET @FileName = ISNULL(@ADI_MessageID,'') + '_' + CONVERT(VARCHAR(8) ,GETDATE(),112) + '_' +  ' TCSPreEdit ' + '_' + ISNULL(@TCSCustomerNumber, 'Unknown')

		UPDATE mapFileCreator 
		SET 
		[FileName] = @FileName,
		ActiveFileCreatorStep = 1,
		mapJobsFTPID = @ADI_FTPID
		WHERE mapJobsId = @intJobsID
		AND mapFileFormatsID = @ADI_FileFormatID

		UPDATE mapFileCreator 
		SET 
		ActiveFileCreatorStep = 0,
		mapJobsFTPID = Null
		WHERE mapJobsId = @intJobsID
		AND mapFileFormatsID <> @ADI_FileFormatID
			
		Set @varLogMsg = 'ADI Report Configured'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	End 
	ELSE
	BEGIN

		UPDATE mapFileCreator 
		SET 
		[FileName] = 'NotUsed',
		ActiveFileCreatorStep = 1,
		mapJobsFTPID = Null
		WHERE mapJobsId = @intJobsID
		AND mapFileFormatsID = @ADI_FileFormatID


		UPDATE mapFileCreator 
		SET 
		ActiveFileCreatorStep = 0,
		mapJobsFTPID = Null
		WHERE mapJobsId = @intJobsID
		AND mapFileFormatsID <> @ADI_FileFormatID

		Set @varLogMsg = 'Non ADI file'
		Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	END
End Try
	
Begin Catch
	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)

	-- Store the Error Message in the var
	Select @varMessage =
	Case @intError
		When 10 Then 'Error at ' + @varLogMsg
		Else 'General Error at #' + Cast(@intError as varchar)
	End

	--This wilAl Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
		
	Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0

	RaisError (@varMessage, 16, 1)

End Catch
End
Go
DBA.StageToDBO
GO
