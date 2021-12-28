CREATE PROCEDURE stage.sp_insert_mapDataSet
(
	@varDataSetName 		varchar(50),
	@varDataSetDesc 		varchar(255),
	@intMasterDataSet 		int,
	@varTicketID			varchar(50),
	@varTicketType			varchar(10),
	@varAuditLogonID 		varchar(50),
	@dteDataChangeDate		datetime,
	@intDataSetID			int		OUTPUT
)

AS

/******************************************************************
Purpose :	This Proc will insert a new Test Data Set row into the mapDataSet table used to govern
		all test data sets in Mapper

Inputs  :	@varDataSetName		-	Data Set Name (Short 50 char)
		@varDataSetDesc		-	Description of Data Set
		@intMasterDataSet	-	Set to 1 for Master data (Cannot be deleted), 0 otherwise
		@varTicketID		-	Identifier for Ticket # reference, 189419 for example
		@varTicketType		-	Type of Ticket, IN, QC, TD, SR, etc.
		@varAuditLogonID	-	<Domain\UserName> combination, ex. 'UP\cma04'
		@dteDataChangeDate	-	Date Time Value assigned when row is entered, ususally getdate()

Returns :   	@intDataSetID 		- 	New Data Set ID created

Authors	:	Richard W Collins	02/17/2014
		QC #189419
		
History	:	
		

Notes	:	DataSetStatus will be set to 1 (active), other values 0 - Inactive, 2 - Deleted

*******************************************************************/

/******************************************************************

	Insert new row into  mapDataSet

*******************************************************************/

INSERT INTO mapDataSet
(
	 DataSetName
	,DataSetDesc
	,MasterDataSet
	,TicketID
	,TicketType
	,AuditLogonID
	,DataChangeDate
	,DataSetStatus
)
SELECT
	 @varDataSetName
	,@varDataSetDesc
	,@intMasterDataSet
	,@varTicketID
	,@varTicketType
	,@varAuditLogonID
	,@dteDataChangeDate
	,1 			-- DataSetStatus (0 Inactive, 1 Active, 2 Deleted)
	
/******************************************************************

	Return new mapDataSetID

*******************************************************************/	

SET @intDataSetID = SCOPE_IDENTITY()

	
RETURN

GO

EXEC	dba.StageToDBO

GO