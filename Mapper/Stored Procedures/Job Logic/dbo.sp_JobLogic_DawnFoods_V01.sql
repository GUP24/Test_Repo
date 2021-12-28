Create Procedure stage.sp_JobLogic_DawnFoods_V01
 (                  
  @intClientID    as int,                   
  @intJobID      as int,                
  @intSystemID  as int,                 
  @intJobRunLogID    as int,                  
  @intTestMode    as int,                  
  @intAuditMode    as int,                  
  @intTrackChanges as int                  
 )                  

As Begin

/******************************************************************                
Purpose : This proc will map CaseCustomizationChange Data to the Dawn Foods V01 output file

Inputs  :	ClientID
			JobID
			SystemID
			JobRunLogID
			TestMode
			AuditMode
			TrackChanges

Returns :	None                

Authors :	Sean Macklin	20-July-2012

Notes :                

*******************************************************************/                
                
Declare @intError    INT        
Declare @intDivClassErr INT              
Declare @varMessage    VARCHAR(255)                
Declare @varSPName    VARCHAR(50)                
Declare @varStoredProc   VARCHAR(200)                
Declare @varLogMsg    VARCHAR(200)                

Set NoCount On
              
Begin Try

	Set @varStoredProc = 'sp_JobLogic_DawnFoods_V01'                

	/******************************************************************                                                          
	  Add the Records to DataIOeEnroll                                            
	*******************************************************************/          
	Set @varLogMsg = 'Add the Records to DataIOeEnroll'                

	Insert Into DataIOGenericVBBilling (
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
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
		Field8, 
		Field9)
	Select Distinct
		@intJobID, 
		@intJobRunLogID, 
		0, 
		@intSystemID, 
		@intClientID, 
		D.mapErrorCode, 
		D.TaxPayerID,																										--KeyField1
		Max (D.ProductID),																									--KeyField2
		Case 
			When Left (D.ProductId,4) = 'Life' And D.PolicyRelationshipCode = 'S' Then 'Spouse'
			When Left (D.ProductId,4) = 'Life' And D.PolicyRelationshipCode = 'C' Then 'Child'
			When Left (D.ProductId,4) = 'Life' Then 'Self'
			When D.ProductId In ('voladd','critical','accident') Then TL.Tier
			Else ''
		End,																												--KeyField3
		Max (Left (D.TaxPayerID,3) + '-' + substring (D.TaxPayerId,4,2) + '-' + right (D.TaxPayerId,4)),					--Employee SSN
		Max (D.OwnerFirstName),																								--First Name
		Max (D.OwnerLastName),																								--Last Name
		Max (D.ProductID),																									--Product Code
--		Case When Max(ChangeCode_PolicyLevel) = 'C' Then Sum (D.PolicyBenefitAmount) Else 0 End,							--Coverage Amount
		Sum (D.PolicyBenefitAmount),																						--Coverage Amount
		Cast (Sum (D.MonthlyPremiumAmount) / count (*) As Money),															--Monthly Premium Amount
		Case 
			When Left (D.ProductId,4) = 'Life' And D.PolicyRelationshipCode = 'S' Then 'Spouse'
			When Left (D.ProductId,4) = 'Life' And D.PolicyRelationshipCode = 'C' Then 'Child'
			When Left (D.ProductId,4) = 'Life' Then 'Self'
			Else ''
		End,																												--Relationship
		Case When D.ProductId In ('voladd','critical','accident') Then TL.Tier Else '' End,									--Tier
		Max (Case When D.ChangeCode_PolicyLevel = '0' Then '' Else D.ChangeCode_PolicyLevel End) As ChangeCode_PolicyLevel	--Action
	From DataIOCaseCustomizationChange D
	Inner Join (Select D2.TaxPayerID, D2.ProductId, D2.OriginalPolicyIssueDate,
						Case
							When Min (D2.PolicyRelationshipCode) = 'C' And Max (D2.PolicyRelationshipCode) = 'S' Then 'EF'
							When Min (D2.PolicyRelationshipCode) = 'C' Then 'EC'
							When Max (D2.PolicyRelationshipCode) = 'S' Then 'ES'
							Else 'EE'
						End	As Tier
				From DataIOCaseCustomizationChange D2
				Where D2.mapJobID = @intJobID
				Group By D2.TaxPayerID, D2.ProductId, D2.OriginalPolicyIssueDate) TL On TL.TaxPayerId = D.TaxPayerID And TL.ProductId = D.ProductID And D.OriginalPolicyIssueDate = TL.OriginalPolicyIssueDate
	WHERE D.mapJobID = @intJobID
		And D.OriginalPolicyIssueDate = (Select Max (D3.OriginalPolicyIssueDate)
										From DataIOCaseCustomizationChange D3
										WHERE	D3.mapJobID = D.mapJobID 
											And D3.TaxPayerID = D.TaxPayerId
											And D3.ProductID = D.ProductID
											And D3.PolicyRelationshipCode = D.PolicyRelationshipCode)
	Group By
		D.mapErrorCode, 
		D.TaxPayerID, 
		D.SourceProductID, 
		Case 
			When Left (D.ProductId,4) = 'Life' And D.PolicyRelationshipCode = 'S' Then 'Spouse'
			When Left (D.ProductId,4) = 'Life' And D.PolicyRelationshipCode = 'C' Then 'Child'
			When Left (D.ProductId,4) = 'Life' Then 'Self'
			When D.ProductId In ('voladd','critical','accident') Then TL.Tier
			Else ''
		End,
		Case 
			When Left (D.ProductId,4) = 'Life' And D.PolicyRelationshipCode = 'S' Then 'Spouse'
			When Left (D.ProductId,4) = 'Life' And D.PolicyRelationshipCode = 'C' Then 'Child'
			When Left (D.ProductId,4) = 'Life' Then 'Self'
			Else ''
		End, 
		Case When D.ProductId In ('voladd','critical','accident') Then TL.Tier Else '' End

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg              

End Try

Begin Catch

	--Get the SP Name                                            
	SELECT @varSPName = OBJECT_NAME(@@PROCID)                                            

	-- Store the Error Message in the var                                            
	Select @varMessage = 'Error Number is:' + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                            

	--This will Raise the Error with the SP Name :: Error Message Set Above                                            
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                     

	/*************************************************************************                                            
	Log Error and Conclude Job Logging to mapDataProcessorMonitor                                            
	*************************************************************************/                                            
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                            

   RAISERROR(@varMessage, 16, 1)                                            
End Catch
End

go
dba.stagetodbo
go
