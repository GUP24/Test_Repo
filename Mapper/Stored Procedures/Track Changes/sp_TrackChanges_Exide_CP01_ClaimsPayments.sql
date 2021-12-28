Create Procedure [STAGE].[sp_TrackChanges_Exide_CP01_ClaimsPayments]  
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
			Exide Claims And Payments
  
Inputs  :   ClientID  
			JobID  
			LoadLogID  
			TestMode  
			AuditMode
			Track Changes  
  
Returns :   None  
  
Authors :	Sean Macklin	26-June-2017
  
History:   
  
Notes:   

Example:	EXEC dbo.[sp_TrackChanges_Exide_CP01_ClaimsPayments]	@intClientID=20012, 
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
	Declare @dtPayStart			datetime 
	Declare @dtPayEnd			datetime 

	Declare @intLastJobRunLogID	int

	Set @varSPName = (Select Name From SysObjects Where ID = @@PROCID) 

	Begin Try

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
			  
			Set @dtPayStart = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate) - 1,0) 
			Set @dtPayEnd = DATEADD(MONTH, DATEDIFF(MONTH, 0, @runDate),0) 
			Set @dtPayEnd = DATEADD(ms, -2, @dtPayEnd) 

			Set @vcRegValue = Null  

			Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RunDate,106)
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

			/******************************************************************  
			  Claim Trailer Mapping  
			*******************************************************************/  
			   
			Set @varLogMsg = 'Claim Trailer Mapping'   
			  
			Declare @ClaimRecords int  
			Declare @TotalAmount Decimal(12,2)  
		  
			Select @ClaimRecords = COUNT(*),
				   @intSystemID = Max(mapSystemID)
  			From DataIOGenericBas  
			Where	mapJobID = @intJobID  
				And mapRecordType = 'CLM'  
				And mapActionCode In ('A','C')	  
			   
			Select @TotalAmount = ISNull(Sum(Convert(Decimal(10,2), Field33)/100), 0)  
			From DataIOGenericBas  
			Where	mapJobID = @intJobID  
				And mapRecordType = 'CLM'  
				And Field33 IS Not Null  
				And mapActionCode In ('A','C')	  

			Declare @key varchar(30)  
			  
			Select @key = Convert(varchar, @runDate, 121)  
			  
			Select @key = Replace(@key, '-','')  
			Select @key = Replace(@key, ' ','')  
			Select @key = Replace(@key, ':','')  
			Select @key = Replace(@key, '.','')  
			  
			Insert Into DataIOGenericBas (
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
				Field3,
				Field4,
				Field5,
				Field6)
			Select
				@intJobID,							-- mapJobID  
				@intJobRunLogID,					-- mapJobRunLogID  
				0,									-- mapDirectionFlag  
				IsNull (@intSystemID,3),			-- mapSystemID  
				@intClientID,						-- mapClientID  
				'CLMTR',							-- mapRecordType  
				Null,								-- mapActionCode  
				Null,								-- mapErrorCode  
				@key,								-- KeyField1  
				@key,								-- KeyField2  
				'CLMTR',							-- KeyField3  
				@ClaimRecords,						-- Record Count  
				Convert(varchar, @TotalAmount),		-- Total Amount Paid  
				Convert(VarChar, @dtPayStart, 101), -- Report Begin Date
				Convert(VarChar, @dtPayEnd, 101),	-- Report End Date
				Null,								-- Filler
				'T'									-- Record Type
		   
			Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

			/******************************************************************  
			  Update Payment Action Code
			*******************************************************************/  
			   
			Set @varLogMsg = 'Update Payment Action Code'
			  
			Update DIO
				Set mapActionCode = ClmDIO.mapActionCode
			From DataIOGenericBas DIO
			Inner Join DataIOGenericBas  ClmDIO
				On	ClmDIO.mapJobID = DIO.mapJobId
				and ClmDIO.mapRecordType = 'CLM'
				and ClmDIO.KeyField2 = DIO.KeyField2
				and ClmDio.mapActionCode In ('A','C')
			Where	DIO.mapJobId = @intJobID
				And DIO.mapRecordType = 'PAY'

			Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

			/******************************************************************  
			  Payment Trailer Mapping  
			*******************************************************************/  
		   
			Set @varLogMsg = 'Payment Trailer Mapping'   
		  
			Declare @PaymentRecords int  
			Declare  @PTotalAmount Decimal(12,2)  

			Select
				@PaymentRecords = COUNT(*)  
			From DataIOGenericBas  
			Where	mapJobID = @intJobID  
				And mapRecordType = 'PAY'
				And mapActionCode In ('A','C')	  

			Select
				@PTotalAmount = ISNull(Sum(Convert(Decimal(10,2), Field12)/100), 0)  
			From DataIOGenericBas  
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
		  
			Insert Into DataIOGenericBas (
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
				Field3,
				Field4,
				Field5,
				Field6)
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
				@PaymentRecords,					-- Record Count  
				Convert(varchar, @PTotalAmount),	-- Total Amount Paid  
				Convert(VarChar, @dtPayStart, 101), -- Report Begin Date
				Convert(VarChar, @dtPayEnd, 101),	-- Report End Date
				Null,								-- Filler
				'T'									-- Record Type
		   
			Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

			/******************************************************************  
			  Formatting - Zero Padding  
			*******************************************************************/  
		   
			Set @varLogMsg = 'Formatting - Zero Padding'  

			Update D  
				Set Field1 = Replace(Str(Replace(Convert(Int,Field1,2),'.',''),15),' ','0'),  
					Field2 = Case
								When Convert (Money, Field2) < 0 Then '-' + Replace(Replace(Str(Replace(Convert(Money,Field2,2),'.',''),14),' ','0'),'-','0')  
								Else Replace(Str(Replace(Convert(Money,Field2,2),'.',''),15),' ','0')  
							End
			From DataIOGenericBas D  
			Where	D.mapJobID = @intJobID  
				And D.mapRecordType In ('PAYTR','CLMTR')

			Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		End
		Else
		Begin
			Set @varLogMsg = 'Skipping since intTrackChanges=1'
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR	
		End

	End Try

	Begin Catch
	   --Get the SP Name
	   SELECT @varSPName = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   SELECT @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RAISERROR(@varMessage, 16, 1)
	End Catch
End	

go
dba.stagetodbo
go
