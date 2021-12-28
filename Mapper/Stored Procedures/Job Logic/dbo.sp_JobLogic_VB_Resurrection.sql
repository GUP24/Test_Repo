Create Procedure stage.sp_JobLogic_VB_Resurrection    
       (      
        @intClientID  as int,       
        @intJobID    as int,      
        @intSystemID as int,    
        @intJobRunLogID  as int,      
        @intTestMode  as int,      
        @intAuditMode  as int,      
        @intTrackChanges  as int    
        )  
As Begin      
  
/******************************************************************      
Purpose : This Proc will perform the custom logic for Resurrection Health Care.      
      
Table(s): DataIOGeneric      
           
Inputs  :   mapClientID      
		   mapJobID      
        
Returns :   None      
      
Authors : Sean Macklin		03-Jan-2012
      
History:  Jeremy Gannaway	01/08/2012
			-Removed EBCN filtering
		  Sean Macklin		10-Jan-2012
			- Fix numeric formats, remove EEID  leading zeros, and Exclude previously sent blank records.
Notes:    
*******************************************************************/      
      
DECLARE @intError    int      
DECLARE @varMessage  varchar(2000)      
DECLARE @varSPName   varchar(100)      
DECLARE @varLogMsg   varchar(255)    
  
SET @varSPName = 'sp_JobLogic_VB_Resurrection'       
    
/******************************************************************      
   Group Employee Records
*******************************************************************/      
       
SET @varLogMsg = 'Group Employee Records'    
  
Insert Into DataIOGeneric (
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
	Field6, 
	Field7, 
	Field8)
Select
	@intJobID, 
	@intJobRunLogID, 
	0, 
	@intSystemID, 
	@intClientID, 
	'REC', 
	VWB.mapActionCode, 
	VWB.mapErrorCode, 
	VWB.SSN, 
	VWB.OwnerLastName + ',' + VWB.OwnerFirstName,
	'D',
	Max (Right (Space (9) + Cast (Cast (VWB.BillDivisionEmployeeIdentifer As Int) As VarChar(9)),9)),	--EEID
	VWB.OwnerLastName + ',' + VWB.OwnerFirstName,														--EMPLOYEE NAME
	VWB.SSN,																							--SSN
	Sum (Case When VWB.ProductId = 'DISAB' Then IsNull (TotalBillPremiumAmount,0) Else 0 End),			--STD
	Sum (Case When VWB.ProductId = 'WL' Then IsNull (TotalBillPremiumAmount,0) Else 0 End),				--VLF
	Sum (Case When VWB.ProductId = 'CRITIL' Then IsNull (TotalBillPremiumAmount,0) Else 0 End),			--CI
	Sum (Case When VWB.ProductId = 'ACC' Then IsNull (TotalBillPremiumAmount,0) Else 0 End),			--ACI
	Sum (IsNull (TotalBillPremiumAmount,0))																--TOTAL
From DataIOVWBBilling VWB
Where	VWB.mapJobID = @intJobID
	And	VWB.mapErrorCode = 0
Group By
	VWB.mapActionCode, 
	VWB.mapErrorCode, 
	VWB.SSN, 
	VWB.OwnerLastName + ',' + VWB.OwnerFirstName,
	VWB.SSN

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
      
IF @@ERROR != 0         
 BEGIN        
  SET @intError = 1        
  GOTO ERRORHANDLER        
 END       
   
/******************************************************************      
   Format Numeric Fields
*******************************************************************/      
       
SET @varLogMsg = 'Format Numeric Fields'
	
Update DataIOGeneric
	Set Field4 = Case When D.Field4 = '0.00' Then '' Else Replace (Field4,'.00','') End,
		Field5 = Case When D.Field5 = '0.00' Then '' Else Replace (Field5,'.00','') End,
		Field6 = Case When D.Field6 = '0.00' Then '' Else Replace (Field6,'.00','') End,
		Field7 = Case When D.Field7 = '0.00' Then '' Else Replace (Field7,'.00','') End,
		Field8 = Case When D.Field8 = '0.00' Then '' Else Replace (Field8,'.00','') End
From DataIOGeneric D
Where D.mapJobId = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
      
IF @@ERROR != 0         
 BEGIN        
  SET @intError = 1        
  GOTO ERRORHANDLER        
 END       
   
/******************************************************************      
   Error Out Previously Sent Blank Records
*******************************************************************/      
       
SET @varLogMsg = 'Error Out Previously Sent Blank Records'    
 
Update DataIOGeneric
	Set mapErrorCode = 1
From DataIOGeneric D
Left Outer Join ArchiveDataIOGenericHistory H
	On	H.mapJobId = D.mapJobId
	And	H.KeyField1 = D.KeyField1
	And	H.KeyField2 = D.KeyField2
	And	H.KeyField3 = D.KeyField3
	And H.mapArchiveIsCurrent = 1
Where	D.mapJobID = @intJobID
	And	D.mapErrorCode = 0
	And IsNull (H.Field8,'xxx') = ''
	And D.Field8 = ''

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg     
      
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
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'    
   ELSE 'General Error at ' + Cast(@intError as varchar)    
  END    
    
 --This will Raise the Error with the SP Name :: Error Message Set Above    
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')    
     
 /*************************************************************************    
  Log Error and Conclude Job Logging to mapDataProcessorMonitor    
 *************************************************************************/    
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0    
     
     
 RAISERROR(@varMessage, 16, 1)    
    
 RETURN    
  
End