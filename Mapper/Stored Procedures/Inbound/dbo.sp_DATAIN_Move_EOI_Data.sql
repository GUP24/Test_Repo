create procedure stage.sp_DATAIN_Move_EOI_Data
	(	@intEmployersID 	as int,
		@intJobsID 			as int
	)
AS

/******************************************************************
Purpose :	This Proc will Load data to DataIn for EOI load

Inputs  :   EmployersID
			JobID
			LoadLogID
		
Returns :   None

Authors	:	Gopala					02/28/2008		TD #2875 (BAEDI)

History:	Gopala					07/07/2008		TD #3054	(BAEDI)
													Updated logic to remove hardcoded EE type. 

Notes:		

Sample:

DECLARE		@intEmployersID		int
DECLARE		@intJobsID			int
DECLARE		@intLogLoadID		int

SET 		@intEmployersID		= 92
SET			@intJobsID 			= 1085
SET			@intLogLoadID 		= -1


exec 		sp_DATAIN_Move_EOI_Data 	@intEmployersID, @intJobsID
*******************************************************************/

SET NOCOUNT ON

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	DECLARE	@intLogLoadID	int
	
	SET @intEmployersID = 	92
	SET @intJobsID = 		1085
	SET	@intLogLoadID		= -1
*/

DECLARE	@intError			int

DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)
DECLARE @varLogMsg			varchar(200)
DECLARE @varStoredProc		varchar(50)

DECLARE @intTestMode		int

DECLARE		@intLogLoadID		int
SET			@intLogLoadID 		= -1

SET @varStoredProc = 'sp_DATAIN_Move_EOI_Data'

/************************************************************
		Delete  Data from DataInBAFFEOIImport
************************************************************/
SET @varLogMsg = 'Delete Employee Data from DataInBAFFEOIImport'

DELETE 
FROM 	DataInBAFFEOIImport
WHERE	[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

/************************************************************
		Insert  Employee Data for DataInEOIESO 
		from  DataInBAFFEOIImport
************************************************************/
SET @varLogMsg = 'Insert into DataInBAFFEOIImport from DataInEOIESO'

INSERT	INTO DataInBAFFEOIImport
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	Div,
	TaxpayerID,
	Filler3,
	Type,
	LastName,
	FirstName,
	Smk,
	Product,
	Status,
	EffDate,
	UWAmt,
	TotalVol,
	StatusAction,
	ErrorFlag,
	ActionFlag
)

SELECT	
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	DependentsMapperID,
	MapperID,
	Div,
	TaxpayerID,
	NULL,
-- TD #3054
	Type,
	LastName,
	FirstName,
	NULL , --  SMK - not mapped to campus
	Product,
	Status,
	EffDate,
	UWAmt,
	TotalVol,
	StatusAction,
	ErrorFlag,
	ActionFlag
FROM 	DataInEOIESO
WHERE	[mapJobsID] = @intJobsID
AND		[Status]	IN ('Approved', 'Declined', 'Closed')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR	

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem inserting DataInBAFFEOIImport Table.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
