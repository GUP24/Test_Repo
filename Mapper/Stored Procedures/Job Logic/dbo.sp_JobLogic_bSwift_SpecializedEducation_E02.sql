Create Procedure [stage].[sp_JobLogic_bSwift_SpecializedEducation_E02]                                                                                              
	(                                                                                                
		@intClientID    as int,                                                                                                 
		@intJobID      as int,                                                                                              
		@intSystemID  as int,                                                                                              
		@intJobRunLogID  as int,                                                                                              
		@intTestMode    as int,                                                                                                
		@intAuditMode    as int,                                                                                                
		@intTrackChanges as int                                                                                                
	)                                                                                                

As Begin

/******************************************************************
Purpose : This Proc will run job-specific logic for the Specialized Education E02

Returns :   None

Authors : Sean Macklin	31-Aug-2012

History:

Notes:
*******************************************************************/                                                                                              
                                                                                              
Declare @intError		int                                 
Declare @varMessage		varchar(255)                    
Declare @varSPName		varchar(50)                                                     
                                                                                              
Declare @varStoredProc	varchar(200)                                                    
Declare @varLogMsg		varchar(500)                                                                                        
                                                                                            
Declare @vcRegValue		Varchar(255)                                                                                                 

/*
	DECLARE @intClientID  int                                         
	DECLARE @intJobID   int                                                                                              
	DECLARE @intJobRunLogID  int                                                                                            
	DECLARE @intTestMode  int                                                                  
	DECLARE @intAuditMode  int                                                                                              
	DECLARE @intTrackChanges int                                                                                              

	SET  @intClientID  = 7038                                                                                         
	SET  @intJobID    = 2406
	SET  @intJobRunLogID  = -1                                                                                              
	SET  @intTestMode   = 1                                                                                              
	SET  @intAuditMode  = 0                                                         
	SET  @intTrackChanges = 0                                                                                              
*/

Begin Try

Set @varSPName = 'sp_JobLogic_bSwift_SpecializedEducation_E02'

/******************************************************************                        
Update Coverage
*******************************************************************/                                                                                                       
Set @varLogMsg = 'Update Coverage'

Select
		Cov.MemberId,
		Max (Case When RowNum = 1 Then Cov.BenefitID Else Null End) As BenefitID1,
		Max (Case When RowNum = 1 Then Cov.PlanCode Else Null End) As PlanCode1,
		Max (Case When RowNum = 1 Then CONVERT(varchar, Cov.BenefitQualifyingDate, 101) Else Null End) As BenefitQualifyingDate1 ,
		Max (Case When RowNum = 1 And Do.TermDate Is Null Then CONVERT(varchar, Cov.BenefitTermDate, 101) Else Null End) As BenefitTermDate1,
		Max (Case When RowNum = 1 Then Cov.BenefitSelectionAmount Else Null End) As BenefitSelectionAmount1,

		Max (Case When RowNum = 2 Then Cov.BenefitID Else Null End) As BenefitID2,
		Max (Case When RowNum = 2 Then Cov.PlanCode Else Null End) As PlanCode2,
		Max (Case When RowNum = 2 Then CONVERT(varchar, Cov.BenefitQualifyingDate, 101) Else Null End) As BenefitQualifyingDate2,
		Max (Case When RowNum = 2 And Do.TermDate Is Null Then CONVERT(varchar, Cov.BenefitTermDate, 101) Else Null End) As BenefitTermDate2,
		Max (Case When RowNum = 2 Then Cov.BenefitSelectionAmount Else Null End) As BenefitSelectionAmount2,

		Max (Case When RowNum = 3 Then Cov.BenefitID Else Null End) As BenefitID3,
		Max (Case When RowNum = 3 Then Cov.PlanCode Else Null End) As PlanCode3,
		Max (Case When RowNum = 3 Then CONVERT(varchar, Cov.BenefitQualifyingDate, 101) Else Null End) As BenefitQualifyingDate3,
		Max (Case When RowNum = 3 And Do.TermDate Is Null Then CONVERT(varchar, Cov.BenefitTermDate, 101) Else Null End) As BenefitTermDate3,
		Max (Case When RowNum = 3 Then Cov.BenefitSelectionAmount Else Null End) As BenefitSelectionAmount3,

		Max (Case When RowNum = 4 Then Cov.BenefitID Else Null End) As BenefitID4,
		Max (Case When RowNum = 4 Then Cov.PlanCode Else Null End) As PlanCode4,
		Max (Case When RowNum = 4 Then CONVERT(varchar, Cov.BenefitQualifyingDate, 101) Else Null End) As BenefitQualifyingDate4,
		Max (Case When RowNum = 4 And Do.TermDate Is Null Then CONVERT(varchar, Cov.BenefitTermDate, 101) Else Null End) As BenefitTermDate4,
		Max (Case When RowNum = 4 Then Cov.BenefitSelectionAmount Else Null End) As BenefitSelectionAmount4,

		Max (Case When RowNum = 5 Then Cov.BenefitID Else Null End) As BenefitID5,
		Max (Case When RowNum = 5 Then Cov.PlanCode Else Null End) As PlanCode5,
		Max (Case When RowNum = 5 Then CONVERT(varchar, Cov.BenefitQualifyingDate, 101) Else Null End) As BenefitQualifyingDate5,
		Max (Case When RowNum = 5 And Do.TermDate Is Null Then CONVERT(varchar, Cov.BenefitTermDate, 101) Else Null End) As BenefitTermDate5,
		Max (Case When RowNum = 5 Then Cov.BenefitSelectionAmount Else Null End) As BenefitSelectionAmount5,

		Max (Case When RowNum = 6 Then Cov.BenefitID Else Null End) As BenefitID6,
		Max (Case When RowNum = 6 Then Cov.PlanCode Else Null End) As PlanCode6,
		Max (Case When RowNum = 6 Then CONVERT(varchar, Cov.BenefitQualifyingDate, 101) Else Null End) As BenefitQualifyingDate6,
		Max (Case When RowNum = 6 And Do.TermDate Is Null Then CONVERT(varchar, Cov.BenefitTermDate, 101) Else Null End) As BenefitTermDate6,
		Max (Case When RowNum = 6 Then Cov.BenefitSelectionAmount Else Null End) As BenefitSelectionAmount6
Into #TmpCoverage
From DataIOeEnroll DO
Inner Join (Select
				MC.MemberID,
				Row_Number() Over (Partition By MC.MemberID Order By
							Case MC.PlanId
								When 78837 Then 1
								When 78618 Then 2
								When 78838 Then 3
								When 78619 Then 4
								When 79254 Then 5
								When 79255 Then 6
								When 78622 Then 7
								When 78836 Then 8
							End) As RowNum,
				Case MC.PlanID
					When 78618 Then 'LM'
					When 78619 Then 'LS'
					When 79254 Then 'LS'
					When 78622 Then 'LC'
					When 78837 Then 'AM'
					When 78838 Then 'AS'
					When 79255 Then 'AS'
					When 78836 Then 'AC'
				End As BenefitId, 
				Case MC.PlanID
					When 78618 Then '5.0N22'
					When 78619 Then '5.AN47'
					When 79254 Then '5.AN47'
					When 78622 Then '5.0M04'
					When 78837 Then '5.0S17'
					When 78838 Then '5.0L02'
					When 79255 Then '5.0L02'
					When 78836 Then '5.0L23'
				End As PlanCode, 
				CONVERT(varchar, MC.CoverageBeginDate, 101) As BenefitQualifyingDate, 
				CONVERT(varchar, MC.CoverageEndDate, 101) As BenefitTermDate, 
				MC.CoverageAmount1 As BenefitSelectionAmount
			From DataIOMemberCoverage MC
			Where
					MC.mapErrorCode Is Null
				And MC.PlanID In (78837,78838,79254,78836,78618,78619,79255,78622)
				And MC.mapJobID = @intJobID) Cov
On Cov.MemberId = DO.MemberId
Where DO.mapJobID = @intJobID  
Group By Cov.MemberId

Update DO
	Set	BenefitID1 = Cov.BenefitID1,
		PlanCode1 = Cov.PlanCode1,
		BenefitQualifyingDate1 = Cov.BenefitQualifyingDate1,
		BenefitTermDate1 = Cov.BenefitTermDate1,
		BenefitSelectionAmount1 = Cov.BenefitSelectionAmount1,

		BenefitID2 = Cov.BenefitID2,
		PlanCode2 = Cov.PlanCode2,
		BenefitQualifyingDate2 = Cov.BenefitQualifyingDate2,
		BenefitTermDate2 = Cov.BenefitTermDate2,
		BenefitSelectionAmount2 = Cov.BenefitSelectionAmount2,

		BenefitID3 = Cov.BenefitID3,
		PlanCode3 = Cov.PlanCode3,
		BenefitQualifyingDate3 = Cov.BenefitQualifyingDate3,
		BenefitTermDate3 = Cov.BenefitTermDate3,
		BenefitSelectionAmount3 = Cov.BenefitSelectionAmount3,

		BenefitID4 = Cov.BenefitID4,
		PlanCode4 = Cov.PlanCode4,
		BenefitQualifyingDate4 = Cov.BenefitQualifyingDate4,
		BenefitTermDate4 = Cov.BenefitTermDate4,
		BenefitSelectionAmount4 = Cov.BenefitSelectionAmount4,

		BenefitID5 = Cov.BenefitID5,
		PlanCode5 = Cov.PlanCode5,
		BenefitQualifyingDate5 = Cov.BenefitQualifyingDate5,
		BenefitTermDate5 = Cov.BenefitTermDate5,
		BenefitSelectionAmount5 = Cov.BenefitSelectionAmount5,

		BenefitID6 = Cov.BenefitID6,
		PlanCode6 = Cov.PlanCode6,
		BenefitQualifyingDate6 = Cov.BenefitQualifyingDate6,
		BenefitTermDate6 = Cov.BenefitTermDate6,
		BenefitSelectionAmount6 = Cov.BenefitSelectionAmount6
From DataIOeEnroll DO
Inner Join #TmpCoverage Cov
On Cov.MemberId = DO.MemberId
Where DO.mapJobID = @intJobID                                                                                                      

Drop Table #TmpCoverage

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

End Try

Begin Catch
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)
                                                                                         
   -- Store the Error Message in the var                        
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                                                

 --This will Raise the Error with the SP Name :: Error Message Set Above            
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                    

   /*************************************************************************                                                                                            
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                                            
   *************************************************************************/                                                                                            
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                                                            


   RAISERROR(@varMessage, 16, 1)                                                                                            

   END CATCH; 
End
