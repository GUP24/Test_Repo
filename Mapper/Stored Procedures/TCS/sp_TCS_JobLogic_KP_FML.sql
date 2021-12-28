Create Procedure [dbo].[sp_TCS_JobLogic_KP_FML]
					(
						@intClientID		as int,
						@intJobID			as int,
						@intSystemID		as int,
						@intJobRunLogID		as int,
						@intTestMode		as int,
						@intAuditMode		as int,
						@intTrackChanges	as int
					)


	As
	Begin

	/******************************************************************
	Purpose	:	This Proc will run job-specific logic for Costco - KP

	Inputs	:	ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
			
	Returns	:	None

	Authors	:	Ray Shannon	16/01/2018

	History	:	

	Notes	:	FMLA

	*******************************************************************/
	Declare @intError    int                                                                           
	Declare @varMessage    varchar(255)                                                                    
	Declare @varSPName    varchar(50)                                                                                                                    
	Declare @varStoredProc   varchar(200)                                         
	Declare @varLogMsg    varchar(500)                                                                                 
	Declare @vcRegValue    varchar(255)                                        
	Declare @dteRunDate    DateTime                                                                   
	Declare @dteReportingPeriodStart  DateTime                                                                                                     
	Declare @dteReportingPeriodEnd   DateTime                                            
	Declare @key     varchar(30)       
	Declare @RunDate				DateTime
	Declare	@sRunDate				VarChar(8)
	Declare	@iRunLogId				Int
	Declare @RecCount				Int;

	/*
	Declare	@intClientID		int
	Declare	@intJobID			int
	Declare	@intJobRunLogID		int
	Declare	@intTestMode		int
	Declare	@intAuditMode		int
	Declare	@intTrackChanges	int

	Set 	@intClientID		= 22043
	SET		@intJobID 			= 2678
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
	*/

		Begin Try

		Set @varStoredProc	= OBJECT_NAME(@@PROCID)

		/******************************************************************
			Get RestoreArchiveFromLoadLogID
		*******************************************************************/	
		Set @varLogMsg = 'Get RestoreArchiveFromLoadLogID'	

		Exec sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'RestoreArchiveFromLoadLogID',
								@vcRegValue OUTPUT
									
		If (@vcRegValue Is Null)
		Begin
			Set @iRunLogId = -1
		End
		Else
		Begin
			Set @iRunLogId = Convert (Int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@iRunLogId)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/******************************************************************                                                                   
		  Set Run Date                                                                                                      
		*******************************************************************/              
		Set @varLogMsg = 'Set Run Date'      
                    
		Exec sp_mapGetDBRegValue @intClientID,                                         
			  @intJobID,                                                                                                       
			  'JobRunDate',                                                                               
			  @vcRegValue OUTPUT                                                                                                      
                                                
		If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)    
		Begin                                                            
		 Set @dteRunDate = GetDate()                               
		End                        
		Else                                                                                            
		Begin                                    
		 Set @dteRunDate = Convert (DateTime, @vcRegValue)                                                                                                      
		End                                                                                   
                                                    
		SET @vcRegValue = NULL                                                                                                      
                                                                                         
		/*                                                                                                      
		   Set Reporting Period Start/End                                                                                
		   to be 30 days in the past from run date                                                                                                      
		*/                                                                                        
		SET @dteReportingPeriodEnd =DATEADD(DAY,-1,@dteRunDate)                                                                                                            
		SET @dteReportingPeriodStart =DATEADD(DAY,-30,@dteReportingPeriodEnd)                                                                                                    
                
                                       
		SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112)                                                                                                                             
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                                                                                             
 
		/******************************************************************  
			Header Record Mapping  
		*******************************************************************/  
		Set @varLogMsg = 'Header Record Mapping'   

		Select @key = 'H'

		Insert Into DataIOGenericFMLA (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2)
		Select Distinct
			@intJobID,														-- mapJobID  
			@intJobRunLogID,												-- mapJobRunLogID  
			0,																-- mapDirectionFlag  
			@intSystemID,													-- mapSystemID  
			@intClientID,													-- mapClientID  
			'H',															-- mapRecordType  
			NULL,															-- mapActionCode  
			NULL,															-- mapErrorCode 
			@key,															-- KeyField1  
			@key,															-- KeyField2  
			@key,															-- KeyField3
			'H',															-- RecordType
			REPLACE(Convert(VarChar(10), @dteRunDate, 101),'/','')			-- Create Date


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
      
		/***********************************************************************************************                                                                                                     
		Notes:                                                                         
    
		************************************************************************************************/                                                                                                        
		Set @varLogMsg = 'Detail Record Mapping'                                                      
                 
                
		INSERT INTO DataIOGenericFMLA (                        
		 mapJobID,                                                                                         
		 mapJobRunLogID,                   
		 mapDirectionFlag,                                                                                    
		 mapSystemID,                                                      
		 mapClientID,  
		 mapRecordType,                                                                                                
		 mapActionCode,                                                                                                
		 mapErrorCode,                                       
		 KeyField1,    
		 KeyField2,                  
		 KeyField3,  
		 Field1,                        -- Record Type					(Field1)
		 Field2,                        -- Location Number				(Field2)
		 Field3,                        -- Location Name				(Field3)
		 Field4,						-- Employee First Name			(Field4)
		 Field5,						-- Employee Last Name			(Field5)
		 Field6,                        -- Employee Number				(Field6)
		 Field7,                        -- Salaried or Hourly			(Field7)
		 Field8,                        -- FTE							(Field8)  
		 Field9,                        -- Date Of Hire					(Field9)
		 Field10,                       -- Location/State Province		(Field10)
		 Field11,						-- Employee Status				(Field11)
		 Field12,						-- LOA Reason Code				(Field12)
		 Field13,						-- Unum Leave Reason			(Field13)
		 Field14,						-- Leave Status					(Field14)
		 Field15,                       -- Leave Request Type			(Field15)
		 Field16,                       -- LOA Benefit Date				(Field16)
		 Field17,						-- LOA Stop Date				(Field17)
		 Field18,                       -- Benefit End Date				(Field18)
		 Field19,						-- Event Type					(Field19)
		 Field20,						-- Deleted On					(Field20)
		 Field21,						-- Deleted Reason				(Field21)
		 Field22,                       -- Job Title					(Field22)
		 Field23,                       -- Department					(Field23)
		 Field60						-- tracking the status 'O/C'    (Field60)
		 )                                                                          
		SELECT DISTINCT                                                                                                
		  @intJobID														-- mapJobID                 
		 ,@intJobRunLogID												-- mapJobRunLogID                                                                                                  
		 ,0																-- mapDirectionFlag                                                                                                  
		 ,@intSystemID													-- mapSystemID                                                                                 
		 ,@intClientID													-- mapClientID                        
		 ,'D'															-- mapRecordType                                                                                                  
		 ,NULL															-- mapActionCode        
		 ,NULL															-- mapErrorCode                                                              
		 ,CAST(L.EventID as Varchar)									-- KeyField1                                       
		 ,CAST(L.EventID as Varchar)									-- KeyField2             
		 ,CAST(L.PeriodID as Varchar)			    					-- KeyField3                                                                              
		 ,'D' as field1							                        -- Record Type					(Field1)
		 ,Right('0000' + CONVERT(NVARCHAR, R8.DepartmentLocationText), 4)-- Location Number				(Field2)
		 ,R8.DepartmentDescriptionText									-- Location Name				(Field3)
		 ,Emp.FirstName													-- Employee First Name			(Field4)
		 ,Emp.LastName													-- Employee Last Name			(Field5)
		 ,ISNULL(EMP.EmployeeID,R8.EmployeeIdentifier)					-- Employee Number				(Field6)
		 ,R8.FTE												 		-- Salaried or Hourly			(Field7)
		 --,CASE
			--WHEN R8.WorkedHoursQuantity = 40 THEN 'Full Time'
			--WHEN R8.WorkedHoursQuantity = 30 THEN 'Part Time'
			--WHEN R8.WorkedHoursQuantity = 20 THEN 'Limited Part Time'
		 --END                       												-- FTE							(Field8) 
		 ,CASE
			WHEN TCSDemo.WeeklyScheduledWorkHours = 40.00 THEN 'Full Time'
			WHEN TCSDemo.WeeklyScheduledWorkHours = 30.00 THEN 'Part Time'
			WHEN TCSDemo.WeeklyScheduledWorkHours = 20.00 THEN 'Limited Part Time'
		 END                       												-- FTE							(Field8)   
		 --,Convert(VarChar(10),Cast(R8.EmployeeAdjustedHireDate  AS DATETIME),101)-- Date Of Hire				(Field9)
		 ,Convert(VarChar(10),Cast(TCSDemo.HireDate  AS DATETIME),101)-- Date Of Hire				(Field9)
		--,R8.WorkStateCode			                       						-- Location/State Province		(Field10)
		,TCSDemo.WorkStateProvince	                       						-- Location/State Province		(Field10)
		 ,R8.EmployeeStatusCode													-- Employee Status				(Field11)
		 ,SAP.SAPLeaveReason													-- LOA Reason Code				(Field12)
		 ,RFL.ShortDescription													-- Unum Leave Reason			(Field13)
		 ,CASE
			WHEN EV.OpenLeaveIndicatorCode = 'O' THEN 'Open'
			Else 'Closed' END                       							-- Leave Status					(Field14)
		 ,'Continuous'                       									-- Leave Request Type			(Field15)
		 ,Convert(VarChar(10),Cast(L.BeginDate  AS DATETIME),101) 				-- LOA Benefit Date				(Field16)
		 ,Convert(VarChar(10),Cast(L.EndDate  AS DATETIME),101)					-- LOA Stop Date				(Field17)
		 ,''                       												-- Benefit End Date				(Field18)
		 ,CAST(L.EventID as varchar) + '-' + CAST(L.PeriodID as Varchar)		-- Event Type					(Field19)
		 ,CASE 
			WHEN L.CurrentStatus = 'Cancelled' THEN Convert(VarChar(10),Cast(EV.BeginDate  AS DATETIME),101)
			ELSE '' END															-- Deleted On					(Field20)
		 ,''			 														-- Deleted Reason				(Field21)
		 ,R8.JobDescriptionText        											-- Job Title					(Field22)
		 ,R8.DepartmentCode            											-- Department					(Field23)
		 ,EV.OpenLeaveIndicatorCode												-- Event Status					(Field60)
 
		FROM DataIOFMLEvent Ev        
		 INNER JOIN DataIOFMLEmployee Emp                                                                      
		  ON Emp.mapJobID   = Ev.mapJobID  
		  and emp.mapJobRunLogID = Ev.mapJobRunLogID                                                                               
		  AND  Emp.PartyID   = Ev.EmployeePartyID
  
		 LEFT JOIN DataIOFMLEventSTDClaim C            
		  ON C.ClaimID = EV.ClaimID          
		  and c.mapjobid = ev.mapJobID
		  and c.mapJobRunLogID = ev.mapJobRunLogID                                                              
 
		 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                   
		  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                                                       
		  AND  Rfl.mapJobID  = ev.mapJobID
		  and rfl.mapJobRunLogID = ev.mapJobRunLogID      

		 INNER JOIN DataIOFMLLeave L                                                                                  
		  ON L.mapJobID = Emp.mapJobID         
		  and l.mapJobRunLogID = Emp.mapJobRunLogID                                                                 
		  AND L.EventID = Ev.EventID   
		  AND L.PeriodTypeCode = 'FULL'                                             
 
		 Inner Join DataIOFMLLeaveProtectionStatus LPPS                                 
		  ON L.mapJobId = LPPS.mapJobId            
		  and l.mapjobrunlogid = lpps.mapjobrunlogid                                      
		  AND L.EventID  = LPPS.EventID                           
		  AND L.PeriodID = LPPS.PeriodID                                                                                                
		  AND LPPS.ProtectionStatusDescription in ('Approved','Pending')                      
		  AND L.mapErrorCode Is Null                        

		 LEFT Outer JOIN DataIOFMLRefLeaveProtectionType LPT  
		  ON LPT.mapJobID = LPPS.mapJobId     
		  and lpt.mapJobRunLogID = lpps.mapjobrunlogid                                                                 
		  AND LPT.ProtectionTypeID = LPPS.ProtectionTypeID          
 
		 inner JOIN DataIOFMLRefLeaveClassification CL        
		  ON CL.mapJobId = Ev.mapJobId   
		  AND CL.ClassificationID = L.ClassificationID 
		  
		 LEFT JOIN DataIOTCSDemo TCSDemo
			On Emp.mapJobID = TCSDemo.mapJobId
			 AND emp.mapJobRunLogID = TCSDemo.mapJobRunLogID
			 AND Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID 	                                                  
 
		 Left  Join dwmapRecord8 R8
			On	R8.mapJobId = Ev.mapJobId
			And	R8.TaxpayerIdentifier = Emp.TaxpayerId 
  
		 Inner Join carCostcoLeaveReasons SAP
			ON SAP.UnumID = RFL.ID                
                 
		 WHERE Ev.mapJobID = @intJobID
			AND Ev.mapJobRunLogID = @intJobRunLogID
			AND ISNULL(Emp.TaxPayerID,'') != ''                                                                                                           
			AND L.PeriodTypeCode = 'FULL'                      
	
                                                                                                 
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg         


		--/******************************************************************  
		--*******************************************************************/  

 
		End Try

		Begin Catch
			Select @varSPName = OBJECT_NAME(@@PROCID)
		 
			-- Store the Error Message in the var 
			Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
			--This will Raise the Error with the SP Name :: Error Message Set Above 
			Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
			/************************************************************************* 
			Log Error and Conclude Job Logging to mapDataProcessorMonitor 
			*************************************************************************/ 
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
			RaisError(@varMessage, 16, 1) 
		End Catch

		End


go
dba.stagetodbo
go
