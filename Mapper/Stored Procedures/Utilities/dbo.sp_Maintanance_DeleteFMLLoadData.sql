Create Procedure stage.sp_Maintanance_DeleteFMLLoadData

As Begin

/******************************************************************
Purpose :
This Proc will remove any unnecessary data From the FML Load tables.
The number of Days which to keep data is specified per job And	can be found in the mapJobFMLDataLoaderConfig table.
If not configuariOn	is specified for a job it will default to 30 Days

Inputs :

Returns : None

Authors : G Finn 02/01/2012

History:

Notes:

Example: EXECUTE [sp_Maintanance_DeleteFMLLoadData]
*******************************************************************/

	Begin Try

		Declare @intmapEmployersID Int = 99999
		Declare @intmapJobsID Int = 1465

		Declare @varMessage Varchar (255)
		Declare @varSPName Varchar (255)
		Declare @intJobRunLogID int
		Declare @varLogMsg varchar(1000)

		Declare @FMLJobList Table
		(
		JobID Int,
		NumberOfDays Int
		)

		Select @varSPName = OBJECT_NAME(@@PROCID)

		Exec sp_mapGetDBRegValue @intmapEmployersID ,
								 @intmapJobsID,
								'CurrentJobRunLogID',
								@intJobRunLogID Output

		Insert Into @FMLJobList
		Select Distinct
			mapJobId,
			ISNULL(KeepXNumberDaysHistory,30)
		From mapJobFMLDataLoaderConfig

		/**************************************************************************************************
		* Delete 1 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEvent (1 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EV
		From FMLEvent EV
		Inner Join @FMLJobList JobLst
			On	EV.mapJobId = JobLst.JobID
			And	EV.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEvent_230 (1 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EV
		From FMLEvent_230 EV
		Inner Join @FMLJobList JobLst
			On	EV.mapJobId = JobLst.JobID
			And	EV.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEvent_231 (1 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EV
		From FMLEvent_231 EV
		Inner Join @FMLJobList JobLst
			On	EV.mapJobId = JobLst.JobID
			And	EV.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEvent_232 (1 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EV
		From FMLEvent_232 EV
		Inner Join @FMLJobList JobLst
			On	EV.mapJobId = JobLst.JobID
			And	EV.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		/**************************************************************************************************
		* Delete 2 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEventSTDClaim (2 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EVSTD
		From FMLEventSTDClaim EVSTD
		Inner Join @FMLJobList JobLst
			On	EVSTD.mapJobId = JobLst.JobID
			And	EVSTD.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventSTDClaim_230 (2 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EVSTD
		From FMLEventSTDClaim_230 EVSTD
		Inner Join @FMLJobList JobLst
			On	EVSTD.mapJobId = JobLst.JobID
			And	EVSTD.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventSTDClaim_231 (2 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EVSTD
		From FMLEventSTDClaim_231 EVSTD
		Inner Join @FMLJobList JobLst
			On	EVSTD.mapJobId = JobLst.JobID
			And	EVSTD.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventSTDClaim_232 (2 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EVSTD
		From FMLEventSTDClaim_232 EVSTD
		Inner Join @FMLJobList JobLst
			On	EVSTD.mapJobId = JobLst.JobID
			And	EVSTD.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		/**************************************************************************************************
		* Delete 3 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEventLeavePeriod (3 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete LP
		From FMLEventLeavePeriod LP
		Inner Join @FMLJobList JobLst
			On	LP.mapJobId = JobLst.JobID
			And	LP.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventLeavePeriod_230 (3 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete LP
		From FMLEventLeavePeriod_230 LP
		Inner Join @FMLJobList JobLst
			On	LP.mapJobId = JobLst.JobID
			And	LP.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventLeavePeriod_231 (3 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete LP
		From FMLEventLeavePeriod_231 LP
		Inner Join @FMLJobList JobLst
			On	LP.mapJobId = JobLst.JobID
			And	LP.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventLeavePeriod_232 (3 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete LP
		From FMLEventLeavePeriod_232 LP
		Inner Join @FMLJobList JobLst
			On	LP.mapJobId = JobLst.JobID
			And	LP.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 4 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEventLeavePeriodIntermittentAbsence (4 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete IM
		From FMLEventLeavePeriodIntermittentAbsence IM
		Inner Join @FMLJobList JobLst
			On	IM.mapJobId = JobLst.JobID
			And	IM.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventLeavePeriodIntermittentAbsence_230 (4 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete IM
		From FMLEventLeavePeriodIntermittentAbsence_230 IM
		Inner Join @FMLJobList JobLst
			On	IM.mapJobId = JobLst.JobID
			And	IM.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventLeavePeriodIntermittentAbsence_231 (4 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete IM
		From FMLEventLeavePeriodIntermittentAbsence_231 IM
		Inner Join @FMLJobList JobLst
			On	IM.mapJobId = JobLst.JobID
			And	IM.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventLeavePeriodIntermittentAbsence_232 (4 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete IM
		From FMLEventLeavePeriodIntermittentAbsence_232 IM
		Inner Join @FMLJobList JobLst
			On	IM.mapJobId = JobLst.JobID
			And	IM.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 5 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEventProtectionEligibility (5 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PE
		From FMLEventProtectionEligibility PE
		Inner Join @FMLJobList JobLst
			On	PE.mapJobId = JobLst.JobID
			And	PE.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventProtectionEligibility_230 (5 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PE
		From FMLEventProtectionEligibility_230 PE
		Inner Join @FMLJobList JobLst
			On	PE.mapJobId = JobLst.JobID
			And	PE.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventProtectionEligibility_231 (5 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PE
		From FMLEventProtectionEligibility_231 PE
		Inner Join @FMLJobList JobLst
			On	PE.mapJobId = JobLst.JobID
			And	PE.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventProtectionEligibility_232 (5 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PE
		From FMLEventProtectionEligibility_232 PE
		Inner Join @FMLJobList JobLst
			On	PE.mapJobId = JobLst.JobID
			And	PE.mapJobRunDate < DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 6 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEventLeavePeriodProtectionStatus (6 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete LPPS
		From FMLEventLeavePeriodProtectionStatus LPPS
		Inner Join @FMLJobList JobLst
			On	LPPS.mapJobId = JobLst.JobID
			And	LPPS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventLeavePeriodProtectionStatus_230 (6 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete LPPS
		From FMLEventLeavePeriodProtectionStatus_230 LPPS
		Inner Join @FMLJobList JobLst
			On	LPPS.mapJobId = JobLst.JobID
			And	LPPS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventLeavePeriodProtectionStatus_231 (6 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete LPPS
		From FMLEventLeavePeriodProtectionStatus_231 LPPS
		Inner Join @FMLJobList JobLst
			On	LPPS.mapJobId = JobLst.JobID
			And	LPPS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventLeavePeriodProtectionStatus_232 (6 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete LPPS
		From FMLEventLeavePeriodProtectionStatus_232 LPPS
		Inner Join @FMLJobList JobLst
			On	LPPS.mapJobId = JobLst.JobID
			And	LPPS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 7 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEventWorkSchedule (7 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EVWS
		From FMLEventWorkSchedule EVWS
		Inner Join @FMLJobList JobLst
			On	EVWS.mapJobId = JobLst.JobID
			And	EVWS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventWorkSchedule_230 (7 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EVWS
		From FMLEventWorkSchedule_230 EVWS
		Inner Join @FMLJobList JobLst
			On	EVWS.mapJobId = JobLst.JobID
			And	EVWS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventWorkSchedule_231 (7 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EVWS
		From FMLEventWorkSchedule_231 EVWS
		Inner Join @FMLJobList JobLst
			On	EVWS.mapJobId = JobLst.JobID
			And	EVWS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEventWorkSchedule_232 (7 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EVWS
		From FMLEventWorkSchedule_232 EVWS
		Inner Join @FMLJobList JobLst
			On	EVWS.mapJobId = JobLst.JobID
			And	EVWS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 8 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEmployeeIndividual (8 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete IND
		From FMLEmployeeIndividual IND
		Inner Join @FMLJobList JobLst
			On	IND.mapJobId = JobLst.JobID
			And	IND.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeIndividual_230 (8 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete IND
		From FMLEmployeeIndividual_230 IND
		Inner Join @FMLJobList JobLst
			On	IND.mapJobId = JobLst.JobID
			And	IND.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeIndividual_231 (8 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete IND
		From FMLEmployeeIndividual_231 IND
		Inner Join @FMLJobList JobLst
			On	IND.mapJobId = JobLst.JobID
			And	IND.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeIndividual_232 (8 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete IND
		From FMLEmployeeIndividual_232 IND
		Inner Join @FMLJobList JobLst
			On	IND.mapJobId = JobLst.JobID
			And	IND.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 9 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEmployeeEmploymentInfo (9 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EEINFO
		From FMLEmployeeEmploymentInfo EEINFO
		Inner Join @FMLJobList JobLst
			On	EEINFO.mapJobId = JobLst.JobID
			And	EEINFO.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeEmploymentInfo_230 (9 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EEINFO
		From FMLEmployeeEmploymentInfo_230 EEINFO
		Inner Join @FMLJobList JobLst
			On	EEINFO.mapJobId = JobLst.JobID
			And	EEINFO.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeEmploymentInfo_231 (9 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EEINFO
		From FMLEmployeeEmploymentInfo_231 EEINFO
		Inner Join @FMLJobList JobLst
			On	EEINFO.mapJobId = JobLst.JobID
			And	EEINFO.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeEmploymentInfo_232 (9 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete EEINFO
		From FMLEmployeeEmploymentInfo_232 EEINFO
		Inner Join @FMLJobList JobLst
			On	EEINFO.mapJobId = JobLst.JobID
			And	EEINFO.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		/**************************************************************************************************
		* Delete 10 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEmployeeTaxPayer (10 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete TX
		From FMLEmployeeTaxPayer TX
		Inner Join @FMLJobList JobLst
			On	TX.mapJobId = JobLst.JobID
			And	TX.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeTaxPayer_230 (10 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete TX
		From FMLEmployeeTaxPayer_230 TX
		Inner Join @FMLJobList JobLst
			On	TX.mapJobId = JobLst.JobID
			And	TX.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeTaxPayer_231 (10 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete TX
		From FMLEmployeeTaxPayer_231 TX
		Inner Join @FMLJobList JobLst
			On	TX.mapJobId = JobLst.JobID
			And	TX.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeTaxPayer_232 (10 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete TX
		From FMLEmployeeTaxPayer_232 TX
		Inner Join @FMLJobList JobLst
			On	TX.mapJobId = JobLst.JobID
			And	TX.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		/**************************************************************************************************
		* Delete 11 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLEmployeeAddress (11 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete ADR
		From FMLEmployeeAddress ADR
		Inner Join @FMLJobList JobLst
			On	ADR.mapJobId = JobLst.JobID
			And	ADR.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeAddress_230 (11 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete ADR
		From FMLEmployeeAddress_230 ADR
		Inner Join @FMLJobList JobLst
			On	ADR.mapJobId = JobLst.JobID
			And	ADR.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeAddress_231 (11 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete ADR
		From FMLEmployeeAddress_231 ADR
		Inner Join @FMLJobList JobLst
			On	ADR.mapJobId = JobLst.JobID
			And	ADR.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLEmployeeAddress_232 (11 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete ADR
		From FMLEmployeeAddress_232 ADR
		Inner Join @FMLJobList JobLst
			On	ADR.mapJobId = JobLst.JobID
			And	ADR.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 12 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLRefReasonForLeave (12 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete RSNLV
		From FMLRefReasonForLeave RSNLV
		Inner Join @FMLJobList JobLst
			On	RSNLV.mapJobId = JobLst.JobID
			And	RSNLV.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefReasonForLeave_230 (12 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete RSNLV
		From FMLRefReasonForLeave_230 RSNLV
		Inner Join @FMLJobList JobLst
			On	RSNLV.mapJobId = JobLst.JobID
			And	RSNLV.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefReasonForLeave_231 (12 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete RSNLV
		From FMLRefReasonForLeave_231 RSNLV
		Inner Join @FMLJobList JobLst
			On	RSNLV.mapJobId = JobLst.JobID
			And	RSNLV.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefReasonForLeave_232 (12 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete RSNLV
		From FMLRefReasonForLeave_232 RSNLV
		Inner Join @FMLJobList JobLst
			On	RSNLV.mapJobId = JobLst.JobID
			And	RSNLV.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 13 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLRefReasonForLeaveDetailed (13 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete RSNLVDT
		From FMLRefReasonForLeaveDetailed RSNLVDT
		Inner Join @FMLJobList JobLst
			On	RSNLVDT.mapJobId = JobLst.JobID
			And	RSNLVDT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefReasonForLeaveDetailed_230 (13 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete RSNLVDT
		From FMLRefReasonForLeaveDetailed_230 RSNLVDT
		Inner Join @FMLJobList JobLst
			On	RSNLVDT.mapJobId = JobLst.JobID
			And	RSNLVDT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefReasonForLeaveDetailed_231 (13 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete RSNLVDT
		From FMLRefReasonForLeaveDetailed_231 RSNLVDT
		Inner Join @FMLJobList JobLst
			On	RSNLVDT.mapJobId = JobLst.JobID
			And	RSNLVDT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefReasonForLeaveDetailed_232 (13 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete RSNLVDT
		From FMLRefReasonForLeaveDetailed_232 RSNLVDT
		Inner Join @FMLJobList JobLst
			On	RSNLVDT.mapJobId = JobLst.JobID
			And	RSNLVDT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1



		/**************************************************************************************************
		* Delete 14 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLRefProtectionStatusReasOn (14 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PSRSN
		From FMLRefProtectionStatusReasOn PSRSN
		Inner Join @FMLJobList JobLst
			On	PSRSN.mapJobId = JobLst.JobID
			And	PSRSN.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefProtectionStatusReasOn_230 (14 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PSRSN
		From FMLRefProtectionStatusReasOn_230 PSRSN
		Inner Join @FMLJobList JobLst
			On	PSRSN.mapJobId = JobLst.JobID
			And	PSRSN.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefProtectionStatusReasOn_231 (14 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PSRSN
		From FMLRefProtectionStatusReasOn_231 PSRSN
		Inner Join @FMLJobList JobLst
			On	PSRSN.mapJobId = JobLst.JobID
			And	PSRSN.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefProtectionStatusReasOn_232 (14 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PSRSN
		From FMLRefProtectionStatusReasOn_232 PSRSN
		Inner Join @FMLJobList JobLst
			On	PSRSN.mapJobId = JobLst.JobID
			And	PSRSN.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		/**************************************************************************************************
		* Delete 15 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLActionHistory (15 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete ACT
		From FMLActionHistory ACT
		Inner Join @FMLJobList JobLst
			On	ACT.mapJobId = JobLst.JobID
			And	ACT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLActionHistory_230 (15 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete ACT
		From FMLActionHistory_230 ACT
		Inner Join @FMLJobList JobLst
			On	ACT.mapJobId = JobLst.JobID
			And	ACT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLActionHistory_231 (15 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete ACT
		From FMLActionHistory_231 ACT
		Inner Join @FMLJobList JobLst
			On	ACT.mapJobId = JobLst.JobID
			And	ACT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLActionHistory_232 (15 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete ACT
		From FMLActionHistory_232 ACT
		Inner Join @FMLJobList JobLst
			On	ACT.mapJobId = JobLst.JobID
			And	ACT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 16 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLPolicyHolderReportGroup (16 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PH
		From FMLPolicyHolderReportGroup PH
		Inner Join @FMLJobList JobLst
			On	PH.mapJobId = JobLst.JobID
			And	PH.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLPolicyHolderReportGroup_230 (16 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PH
		From FMLPolicyHolderReportGroup_230 PH
		Inner Join @FMLJobList JobLst
			On	PH.mapJobId = JobLst.JobID
			And	PH.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLPolicyHolderReportGroup_231 (16 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PH
		From FMLPolicyHolderReportGroup_231 PH
		Inner Join @FMLJobList JobLst
			On	PH.mapJobId = JobLst.JobID
			And	PH.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLPolicyHolderReportGroup_232 (16 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PH
		From FMLPolicyHolderReportGroup_232 PH
		Inner Join @FMLJobList JobLst
			On	PH.mapJobId = JobLst.JobID
			And	PH.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 17 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLRefLeavePeriodClassificatiOn (17 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete CLS
		From FMLRefLeavePeriodClassificatiOn	CLS
		Inner Join @FMLJobList JobLst
			On	CLS.mapJobId = JobLst.JobID
			And	CLS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefLeavePeriodClassificatiOn_230 (17 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete CLS
		From FMLRefLeavePeriodClassificatiOn_230	CLS
		Inner Join @FMLJobList JobLst
			On	CLS.mapJobId = JobLst.JobID
			And	CLS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefLeavePeriodClassificatiOn_231 (17 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete CLS
		From FMLRefLeavePeriodClassificatiOn_231	CLS
		Inner Join @FMLJobList JobLst
			On	CLS.mapJobId = JobLst.JobID
			And	CLS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefLeavePeriodClassificatiOn_232 (17 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete CLS
		From FMLRefLeavePeriodClassificatiOn_232	CLS
		Inner Join @FMLJobList JobLst
			On	CLS.mapJobId = JobLst.JobID
			And	CLS.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


		/**************************************************************************************************
		* Delete 18 of 18 
		**************************************************************************************************/
		Set @varLogMsg = 'Started Delete FMLRefLeavePeriodProtectionType (18 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PPT
		From FMLRefLeavePeriodProtectionType PPT
		Inner Join @FMLJobList JobLst
			On	PPT.mapJobId = JobLst.JobID
			And	PPT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefLeavePeriodProtectionType_230 (18 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PPT
		From FMLRefLeavePeriodProtectionType_230 PPT
		Inner Join @FMLJobList JobLst
			On	PPT.mapJobId = JobLst.JobID
			And	PPT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefLeavePeriodProtectionType_231 (18 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PPT
		From FMLRefLeavePeriodProtectionType_231 PPT
		Inner Join @FMLJobList JobLst
			On	PPT.mapJobId = JobLst.JobID
			And	PPT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @varLogMsg = 'Started Delete FMLRefLeavePeriodProtectionType_232 (18 of 18)'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Delete PPT
		From FMLRefLeavePeriodProtectionType_232 PPT
		Inner Join @FMLJobList JobLst
			On	PPT.mapJobId = JobLst.JobID
			And	PPT.mapJobRunDate< DateAdd(Day,-JobLst.NumberOfDays,GetDate())

		Set @varLogMsg = 'Completed deleting ' + Cast (@@RowCount As VarChar) + ' records'
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1


	End Try

	Begin Catch
		--Get the SP Name From the SysObjects Table
		Select @varSPName = Name From SysObjects Where ID = @@PROCID

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + IsNull (@varMessage,'')
		RaisError (@varMessage, 16, 1)

	End Catch
End
Go

Exec dba.StageToDbo
Go
