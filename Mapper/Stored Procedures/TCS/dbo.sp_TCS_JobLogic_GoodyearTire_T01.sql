Create Procedure stage.sp_TCS_JobLogic_GoodyearTire_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for GoodyearTire

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Rachel Farris December 4, 2019 TASK0389485

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
        Declare	@dteRunDate as datetime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22246
	SET @intJobID = 7040
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_MnTBank_T01'

	Begin Try
		 /******************************************************************                                                                    
          Set Run Date                                                                    
          *******************************************************************/                                                                     
          SET @varLogMsg = 'Set Run Date'                                                            
                                                                    
          EXEC sp_mapGetDBRegValue @intClientID,                                                           
                   @intJobID,                                                           
                   'JobRunDate',                           
                   @vcRegValue OUTPUT                                                          
              
          IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                                          
          BEGIN                                                          
                   SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                                                         
          END                                                
          ELSE                                                          
          BEGIN                                                       
                   SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                              
          END

	 

		
		/******************************************************************
		Update Header
		******************************************************************/          
		SET @varLogMsg = 'Update DataIOTCSHeader'          
		 
		 		
		 	Update HDR   
				Set ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000',    
					HDR.CustomerName = me.EmployerName,    
					HDR.CustomerNumber = me.SourceExternalID,  
					HDR.EnrollmentType = 1,
					HDR.Fileversion = '2019V001-MAPPER'
				From DataIOTCSHeader HDR   
				Inner Join mapEmployers me    
					on me.mapEmployersID = @intClientID 
					WHERE HDR.mapJobID = @intJobID   
					AND HDR.mapDirectionFlag = 0   
					AND HDR.mapErrorCode is NULL 

					 		  
		 	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		 	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

		 
		 
			/******************************************************************
		 	Delete Header from ADI layout
		 	******************************************************************/         
		 	SET @varLogMsg = 'Delete Header label from dataIOGeneric_200'          
		 		 
		
		  		Delete from dataIOGeneric_200 
				Where mapJobID = @intJobID 
				AND Field1 LIKE'%EEID%'
		 		  
		 		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
			 	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
		
		
		/*****************************************************************************
         Update Demo sickpayhours from dataiogeneric_200
         ******************************************************************************/
			Set @varLogMsg = 'Update DataIOTCSDemo Sick Pay Hours'
          	    
			update demo
				set demo.sickpayhours = 
						Case WHEN CONVERT(DECIMAL,Gen.Field2) < 0 
					      THEN '000000'
						 else 
						 Right(Replace('000000' + (cast(cast(gen.field2 as decimal(6,2)) as varchar(10))),'.',''),6)
						End,
				    demo.Occupation =
						CASE WHEN GEN.Field3 IS NOT NULL THEN
							 demo.occupation + ' , ' + GEN.Field3
						else demo.occupation
						End 
				From DataIOTCSDemo demo   
				Inner Join dataiogeneric_200 GEN    
					on  gen.mapjobid = @intJobID
					and gen.mapclientid = @intClientID
					AND demo.EmployeeID = GEN.Field1
				WHERE demo.mapJobID = @intJobID
				    AND demo.mapclientid = @intClientID   
					AND demo.mapDirectionFlag = 0   
					AND demo.mapErrorCode is NULL                   

			Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	
	End Try
	
	Begin Catch
	
	--Get the SP Name from the SysObjects Table
	Select @varSPName = Name
	From SysObjects
	Where ID = @@PROCID

	-- Store the Error Message in the var
	Select @varMessage =
	Case @intError
		When 10 Then 'Error at ' + @varLogMsg
		Else 'General Error at #' + Cast(@intError as varchar)
	End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	RaisError (@varMessage, 16, 1)

	End Catch
	
End

go
dba.stagetodbo
go