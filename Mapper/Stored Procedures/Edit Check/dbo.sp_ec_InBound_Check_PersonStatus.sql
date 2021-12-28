SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_ec_InBound_Check_PersonStatus    Script Date: 4/5/2002 10:25:40 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_ec_InBound_Check_PersonStatus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_ec_InBound_Check_PersonStatus]
GO

CREATE PROCEDURE [dbo].[sp_ec_InBound_Check_PersonStatus] (
	@intEmployersID 			int,
	@intJobsID 					int,
	@varTableName 				varchar(50),
	@chrSSN						char(11),
	@intEEPersonStatusID		int,
	@intEEPersonStatusID_old	int,
	@dteHireDate				datetime,
	@dteHireDate_old 			datetime,
	@dteTerminationDate 		datetime,
	@dteTerminationDate_old		datetime,
	@dteRetirementDate 			datetime,
	@dteRetirementDate_old		datetime,
	@dteLeaveofAbsenceDate		datetime,
	@dteLeaveofAbsenceDate_old	datetime,
	@dteDeathDate				datetime,
	@dteDeathDate_old			datetime,
	@dteLOAReturnDate 			datetime,
	@dteLOAReturnDate_old		datetime,
	@dteLTDDate 				datetime,
	@dteLTDDate_Old				datetime,
	@dteLTDReturnDate 			datetime,
	@dteLTDReturnDate_Old		datetime,
	@varErrorType 				char(1) 	= Null,
	@intInternalReview 			int 		= Null,
	@intExternalReview 			int 		= Null,
	@RetVal						int		OUTPUT
	)
	
AS

/******************************************************************
Purpose :   This Proc will process most of the information for Euro BeniSource COBRA pull

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		??/??/????

History:	Christopher Richards 		12/14/2003		Created
			Thuy Bui					01/27/2004		Modified
														Cannot change person status from 1 (termination) to 4 (LOA)
*******************************************************************/

SET NOCOUNT ON

DECLARE @intMapErrorCodesID 		int
DECLARE @iErrNo 					int
DECLARE @intInternalReviewDefault	int
DECLARE @intExternalReviewDefault	int

DECLARE @chrErrorTypeDefault		char(1)
DECLARE @varSelect 					varchar(8000)
DECLARE @vcMsg 						varchar(1000)

DECLARE @intErrorFlag				int
DECLARE	@intReturn					int

DECLARE @intRecordID				int


--Set the Default for the Update Flag
SET 	@intErrorFlag 	= 0
SET	@RetVal = 0
SET	@intRecordID 	= NULL

--Get the RecordID from the BAFF Table
IF @varTableName = 'BAFFInEmployees'
	BEGIN
	
	SELECT @intRecordID = RecordID
	FROM   BAFFInEmployees
	WHERE  mapEmployersID = @intEmployersID
	AND    mapJobsID = @intJobsID
	AND    SSN = @chrSSN
	
	END
	
IF @intRecordID = NULL 
	BEGIN
	SET @RetVal = 0
	Return
	END
	

if (@intEEPersonStatusID_old = @intEEPersonStatusID)
	BEGIN
	SET @RetVal = 1
	RETURN
	END
ELSE
	BEGIN
	/****************************************
	--OLD STATUS = Active
	****************************************/
        if @intEEPersonStatusID_old = 14
        	BEGIN
                -- if terminated
                if (@intEEPersonStatusID in (1, 6, 5, 13, 15, 16) )
                	BEGIN
                        if (@dteTerminationDate is null) or (@dteTerminationDate < @dteHireDate)
                        	BEGIN
                        	EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_Term', @intRecordID, 'TerminationDate', @varTableName
                        	SET @intErrorFlag = 1
                        	END
                        END
                        
                -- person retired
                if (@intEEPersonStatusID in (3, 9) )
                	BEGIN
                        if (@dteRetirementDate is null) or (@dteRetirementDate < @dteHireDate)
                        	BEGIN
                        	EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_Retire', @intRecordID, 'RetirementDate', @varTableName
                        	SET @intErrorFlag = 1
                        	END
                        END
                -- person taking leave of abcense
                if (@intEEPersonStatusID in (10, 4) )
                	BEGIN
                       	if (@dteLeaveofAbsenceDate is null) or (@dteLeaveofAbsenceDate < @dteHireDate)
                        	BEGIN
                        	EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LOA', @intRecordID, 'LeaveOfAbsenceDate', @varTableName
                        	SET @intErrorFlag = 1
                        	END
                        END
                -- new status is dead
                if (@intEEPersonStatusID = 2)
                	BEGIN
                        if (@dteDeathDate is null) or (@dteDeathDate < @dteHireDate)
                        	BEGIN
                        	EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_Death', @intRecordID, 'DeathDate', @varTableName
                        	SET @intErrorFlag = 1
                        	END
                        END
                -- HTB CODECHANGE 20020827
                -- new status is long term disability
                if (@intEEPersonStatusID = 17)
                	BEGIN
                		-- LTD date should not be null
                        if (@dteLTDDate is null)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LTD_LTDDateNull', @intRecordID, 'LTDDate', @varTableName
								SET @intErrorFlag = 1
                        	END
						-- LTD Date should not be greater than Today date
                        if (@dteLTDDate > GETDATE())
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LTD_LTDGTToday', @intRecordID, 'LTDDate', @varTableName
								SET @intErrorFlag = 1
                        	END
						-- LTD Date should be greater Than Hire Date
                        if (@dteLTDDate < @dteHireDate)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LTD_LTDLTHD', @intRecordID, 'HireDate', @varTableName
								SET @intErrorFlag = 1
                        	END
						-- LTD Return Date if present should be greater than LTD Date
                        if (@dteLTDReturnDate is not null) and
                        	(@dteLTDReturnDate < @dteLTDDate)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LTD_LTDRDLTLTD', @intRecordID, 'LTDReturnDate', @varTableName
								SET @intErrorFlag = 1
                        	END
						-- Retirement Date should not change
                        if (@dteRetirementDate != @dteRetirementDate_Old)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LTD_RDChanged', @intRecordID, 'RetirementDate', @varTableName
								SET @intErrorFlag = 1
                        	END
                		-- Death date should be null
                        if (@dteDeathDate is not null)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LTD_DDNotNull', @intRecordID, 'DeathDate', @varTableName
								SET @intErrorFlag = 1
                        	END
						-- Termination Date should not change
                        if (@dteTerminationDate != @dteTerminationDate_Old)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LTD_TDChanged', @intRecordID, 'TerminationDate', @varTableName
								SET @intErrorFlag = 1
                        	END
						-- Hire Date should not change
                        if (@dteHireDate != @dteHireDate_Old)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LTD_HDChanged', @intRecordID, 'HireDate', @varTableName
								SET @intErrorFlag = 1
                        	END
						-- LeaveofAbsenceDate Date should not change
                        if (@dteLeaveofAbsenceDate != @dteLeaveofAbsenceDate_Old)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LTD_LOAChanged', @intRecordID, 'LeaveOfAbsenceDate', @varTableName
								SET @intErrorFlag = 1
                        	END
						-- LeaveofAbsenceReturnDate Date should not change
                        if (@dteLOAReturnDate != @dteLOAReturnDate_Old)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Active_LTD_LOARDChanged', @intRecordID, 'LOAReturnDate', @varTableName
								SET @intErrorFlag = 1
                        	END
                    END
 		END

	/****************************************
	--OLD STATUS = TERMINATED, LAYOFF, term w/ pay
	****************************************/
        else if (@intEEPersonStatusID_old in (1, 5, 6, 13, 15, 16) )
        	BEGIN
        		-- HTB CODECHANGE 20020827
				if (@intEEPersonStatusID = 14)		-- Active
					BEGIN
						IF (@dteTerminationDate is not null)
							BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Term_Active', @intRecordID, 'TerminationDate', @varTableName
								SET @intErrorFlag = 1
							END
							
						if (@dteHireDate < @dteHireDate_Old)
							BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Term_Active', @intRecordID, 'HireDate', @varTableName
								SET @intErrorFlag = 1
							END
/*							
						if (@dteHireDate < @dteTerminationDate)
							BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Term_Active', @intRecordID, 'HireDate', @varTableName
								SET @intErrorFlag = 1
							END
*/							
						IF (@dteHireDate != @dteHireDate_Old) 
							IF (@dteHireDate < @dteTerminationDate_Old)
								BEGIN
									EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Term_Active', @intRecordID, 'HireDate', @varTableName
									SET @intErrorFlag = 1
								END
								
						IF (@dteLeaveofAbsenceDate != @dteLeaveofAbsenceDate_Old) 
							BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Term_Active', @intRecordID, 'LeaveOfAbsenceDate', @varTableName
								SET @intErrorFlag = 1
							END

						IF (@dteLOAReturnDate != @dteLOAReturnDate_Old) 
							BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Term_Active', @intRecordID, 'LOAReturnDate', @varTableName
								SET @intErrorFlag = 1
							END

						IF (@dteRetirementDate != @dteRetirementDate_Old) 
							BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Term_Active', @intRecordID, 'RetirementDate', @varTableName
								SET @intErrorFlag = 1
							END

						IF (@dteDeathDate is not null)
							BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Term_Active', @intRecordID, 'DeathDate', @varTableName
								SET @intErrorFlag = 1
							END
					END

        		-- TNB CODECHANGE 20040127
				if (@intEEPersonStatusID_old = 1 AND @intEEPersonStatusID IN (4, 10, 18))		-- LOA
					BEGIN
						EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Term_LOA', @intRecordID, 'PersonStatusID', @varTableName
						SET @intErrorFlag = 1
					END
			END
		
	/****************************************
        -- OLD STATUS - LEAVE OF ABSCENCE
	****************************************/
        else if (@intEEPersonStatusID_old in (4, 10, 19, 20) )
        	BEGIN
                if (@intEEPersonStatusID in (1, 5, 6, 13, 15) )    --terminated
                	BEGIN
                        if (@dteTerminationDate is null) or (@dteTerminationDate < @dteLeaveofAbsenceDate_old)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_LOA_Term', @intRecordID, 'TerminationDate', @varTableName
								SET @intErrorFlag = 1
                        	END
                        END
                else if (@intEEPersonStatusID = 2)
                	BEGIN
			if (@dteDeathDate is null) or (@dteDeathDate < @dteLeaveofAbsenceDate_old)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_LOA_Death', @intRecordID, 'DeathDate', @varTableName
								SET @intErrorFlag = 1
                        	END
                        END
                else if (@intEEPersonStatusID in (3, 9) )    --Retired
                	BEGIN
                        if (@dteRetirementDate is null) or (@dteRetirementDate < @dteLeaveofAbsenceDate_old)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_LOA_Retire',@intRecordID,'RetirementDate',@varTableName
								SET @intErrorFlag = 1
                        	END
                        END
                else if (@intEEPersonStatusID = 14)    --- active
                	BEGIN
                        if (@dteLOAReturnDate IS NULL)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_LOAReturnDate_Is_Null', @intRecordID, 'LeaveOfAbsenceReturnDate', @varTableName
								SET @intErrorFlag = 1
                        	END
                        	
                        if (@dteLOAReturnDate < @dteLeaveofAbsenceDate)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_LOA_Active', @intRecordID, 'LeaveOfAbsenceReturnDate', @varTableName
								SET @intErrorFlag = 1
                        	END
                        	
                        if (@dteLOAReturnDate < @dteLeaveofAbsenceDate_old)
                        	BEGIN
								EXEC sp_map_InsertError @intJobsID, 'PersonStatus_LOA_Active', @intRecordID, 'LeaveOfAbsenceReturnDate', @varTableName
								SET @intErrorFlag = 1
                        	END
                        END
		END
	
	/****************************************
        --OLD STATUS IS RETIRED
	****************************************/
        else if (@intEEPersonStatusID_old in (3, 9) )
        	BEGIN
                if (@intEEPersonStatusID = 14)
                	BEGIN
                        if (@dteHireDate is null) or (@dteHireDate < @dteRetirementDate_old)
                        	BEGIN
                        	EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Retire_Active',@intRecordID,'HireDate',@varTableName
                        	SET @intErrorFlag = 1
                        	END
                        END
                if (@intEEPersonStatusID = 2)
                	BEGIN
                        if (@dteDeathDate is null) or (@dteDeathDate < @dteRetirementDate_old)
                        	BEGIN
                        	EXEC sp_map_InsertError @intJobsID, 'PersonStatus_Retire_Death',@intRecordID,'DeathDate',@varTableName
                        	SET @intErrorFlag = 1
                        	END
                        END
		END
	END



IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 1

		GOTO ERRORHANDLER
	END



IF @intErrorFlag = 1
	BEGIN

	SET @varSelect = 'UPDATE ' + @varTableName + '
				SET 	ErrorFlag = 1 
				WHERE 	mapEmployersID = ' + CAST(@intEmployersID AS VARCHAR) + '
				AND  	mapJobsID = ' + CAST(@intJobsID AS VARCHAR) + '
				AND 	RecordID = ' + CAST(@intRecordID AS VARCHAR) + '
				AND	(ERRORFLAG = 0 OR ERRORFLAG IS NULL)'
 		    	
	-- PRINT (@varSelect)
	EXEC(@varSelect)

	END
	
	


IF @@ERROR != 0
	BEGIN
		SET @iErrNo = 2

		GOTO ERRORHANDLER
	END


IF @intErrorFlag = 0
	SET @RetVal = 1
	

RETURN

ERRORHANDLER:
	SELECT @vcMsg = 
		CASE @iErrNo
			WHEN 1 THEN 'sp_ec_InBound_Check_PersonStatus :: Problem Determining PersonStatus'

			WHEN 2 THEN 'sp_ec_InBound_Check_PersonStatus :: Cannot insert into mapErrors using SQL statement ' + char(13) + @varSelect
		END

	RAISERROR(@vcMsg, 16, 1)

	RETURN






GO


SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

