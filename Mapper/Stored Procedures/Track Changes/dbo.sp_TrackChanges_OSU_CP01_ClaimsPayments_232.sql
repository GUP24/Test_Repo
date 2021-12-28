Create Procedure stage.sp_TrackChanges_OSU_CP01_ClaimsPayments_232  
        (    
          @intClientID		 as int,     
          @intJobID			 as int, 
          @intJobRunLogID	 as int,    
          @intTestMode		 as int,    
          @intAuditMode		 as int,
          @intTrackChanges	 as int         
        )    

As Begin

/******************************************************************  
Purpose :	This Proc will perform post-track change logic for the 
			Ohio State University Claims And Payments
  
Inputs  :   ClientID  
			JobID  
			LoadLogID  
			TestMode  
			AuditMode
			Track Changes  
  
Returns :   None  
  
Authors :	Sean Macklin	16-June-2011
  
History:   
  
Notes:   

Example:	EXEC dbo.[sp_TrackChanges_OSU_CP01_ClaimsPayments]	@intClientID=20012, 
														@intJobID=1461, 
														@intJobRunLogID =-1,
														@intTestMode=0,
														@intAuditMode=0,
														@intTrackChanges=1
														
*******************************************************************/  
  
Declare @intError			int  
Declare @varMessage			varchar(2000)  
Declare @varSPName			varchar(100)  
Declare @varLogMsg			varchar(255)
Declare	@vcRegValue			varchar(255)
Declare @runDate			datetime  
Declare @intSystemID		as int

Declare @intLastJobRunLogID	int

 SET  @varSPName = object_name(@@procid)   

If(@intTrackChanges = 1)
Begin

	/******************************************************************  
	  Set Run Date  
	*******************************************************************/   
	Set @varLogMsg = 'Set Run Date'   
	  
	Exec sp_mapGetDBRegValue @intClientID,   
			@intJobID,   
			'JobRunDate',  
			@vcRegValue Output
	         
	If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)  
	Begin
	 Set @runDate = GetDate()  
	End
	Else
	Begin
	 Set @runDate = Convert(datetime, @vcRegValue)  
	End
	  
	Set @vcRegValue = Null  

	If @@ERROR != 0     
	Begin    
		Set @intError = 1    
		Goto ErrorHandler    
	End 

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************  
	  Claim Trailer Mapping  
	*******************************************************************/  
	   
	Set @varLogMsg = 'Claim Trailer Mapping'   
	  
	Declare @ClaimRecords int  
	Declare @TotalAmount Decimal(12,2)  
  
	Select @ClaimRecords = COUNT(*),
		   @intSystemID = Max(mapSystemID)
  	From DataIOGeneric_232  
	Where	mapJobID = @intJobID  
		And mapRecordType = 'CLM'  
		And mapActionCode In ('A','C')	  
	   
	Select @TotalAmount = ISNull(Sum(Convert(Decimal(10,2), Field36)/100), 0)  
	From DataIOGeneric_232  
	Where	mapJobID = @intJobID  
		And mapRecordType = 'CLM'  
		And Field36 IS Not Null  
		And mapActionCode In ('A','C')	  

	Declare @key varchar(30)  
	  
	Select @key = Convert(varchar, @runDate, 121)  
	  
	Select @key = Replace(@key, '-','')  
	Select @key = Replace(@key, ' ','')  
	Select @key = Replace(@key, ':','')  
	Select @key = Replace(@key, '.','')  
	  
	Insert Into DataIOGeneric_232 (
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
		Field2,
		Field3)  
	Select
		@intJobID,						-- mapJobID  
		@intJobRunLogID,				-- mapJobRunLogID  
		0,								-- mapDirectionFlag  
		IsNull (@intSystemID,3),		-- mapSystemID  
		@intClientID,					-- mapClientID  
		'CLMTR',						-- mapRecordType  
		Null,							-- mapActionCode  
		Null,							-- mapErrorCode  
		@key,							-- KeyField1  
		@key,							-- KeyField2  
		'CLMTR',						-- KeyField3  
		'TRAILER',						-- Record Type  
		@ClaimRecords,					-- Record Count  
		Convert(varchar, @TotalAmount)	-- Total Amount Paid  
   
	If @@ERROR != 0
	Begin
		Set @intError = 1
		Goto ErrorHandler
	End

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************  
	  Update Payment Action Code
	*******************************************************************/  
	   
	Set @varLogMsg = 'Update Payment Action Code'
	  
	Update DIO
		Set mapActionCode = ClmDIO.mapActionCode
	From DataIOGeneric_232 DIO
	Inner Join DataIOGeneric_232  ClmDIO
		On	ClmDIO.mapJobID = DIO.mapJobId
		and ClmDIO.mapRecordType = 'CLM'
		and ClmDIO.KeyField2 = DIO.KeyField2
		and ClmDio.mapActionCode In ('A','C')
	Where	DIO.mapJobId = @intJobID
		And DIO.mapRecordType = 'PAY'

	If @@ERROR != 0
	Begin
		Set @intError = 1
		Goto ErrorHandler
	End

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************  
	  Payment Trailer Mapping  
	*******************************************************************/  
   
	Set @varLogMsg = 'Payment Trailer Mapping'   
  
	Declare @PaymentRecords int  
	Declare  @PTotalAmount Decimal(12,2)  

	Select
		@PaymentRecords = COUNT(*)  
	From DataIOGeneric_232  
	Where	mapJobID = @intJobID  
		And mapRecordType = 'PAY'
		And mapActionCode In ('A','C')	  

	Select
		@PTotalAmount = ISNull(Sum(Convert(Decimal(10,2), Field12)/100), 0)  
	From DataIOGeneric_232  
	Where	mapJobID = @intJobID  
		And mapRecordType = 'PAY'  
		And Field12 IS Not Null
		And mapActionCode In ('A','C') 
  
	Declare @Pkey varchar(30)  
  
	Select @Pkey = Convert(VarChar, @runDate, 121)  
  
	Select @Pkey = Replace(@Pkey, '-','')  
	Select @Pkey = Replace(@Pkey, ' ','')  
	Select @Pkey = Replace(@Pkey, ':','')  
	Select @Pkey = Replace(@Pkey, '.','')  
  
	Insert Into DataIOGeneric_232 (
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
		Field2,
		Field3)  
	Select
		@intJobID,							-- mapJobID  
		@intJobRunLogID,					-- mapJobRunLogID  
		0,									-- mapDirectionFlag  
		IsNull (@intSystemID,3),			-- mapSystemID  
		@intClientID,						-- mapClientID  
		'PAYTR',							-- mapRecordType  
		Null,								-- mapActionCode  
		Null,								-- mapErrorCode  
		@Pkey,								-- KeyField1  
		@Pkey,								-- KeyField2  
		'PAYTR',							-- KeyField3  
		'TRAILER',							-- Record Type  
		@PaymentRecords,					-- Record Count  
		Convert(varchar, @PTotalAmount)		-- Total Amount Paid  
   
	If @@ERROR != 0
	Begin
		Set @intError = 1
		Goto ErrorHandler
	End

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	/******************************************************************  
	  Formatting - Zero Padding  
	*******************************************************************/  
   
	Set @varLogMsg = 'Formatting - Zero Padding'  

	Update D  
		Set Field2 = Replace(Str(Replace(Convert(Int,Field2,2),'.',''),15),' ','0'),  
			Field3 = Case
						When Convert (Money, Field3) < 0 Then '-' + Replace(Replace(Str(Replace(Convert(Money,Field3,2),'.',''),14),' ','0'),'-','0')  
						Else Replace(Str(Replace(Convert(Money,Field3,2),'.',''),15),' ','0')  
					End
	From DataIOGeneric_232 D  
	Where	D.mapJobID = @intJobID  
		And D.mapRecordType In ('PAYTR','CLMTR')

	If @@ERROR != 0
	Begin
		Set @intError = 1
		Goto ErrorHandler
	End

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

End
Else
Begin
	Set @varLogMsg = 'Skipping since intTrackChanges=1'
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	
End

Return

ErrorHandler:  
 	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	Select @varMessage = 
		Case @intError
			When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
			Else 'General Error at ' + Cast(@intError as varchar)
		End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RaisError (@varMessage, 16, 1)

	Return
End	

go
dba.stagetodbo
go
