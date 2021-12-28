CREATE PROCEDURE [dbo].[sp_br_Clean834ArchiveTables]
						
AS


/******************************************************************
Purpose :	This Proc will Clear all data from the ArchiveDataOut834XXX Tables


Inputs  :  	@intJobsID
		
Returns :  	None

Authors	:	Richard W Collins		07/21/2008

History:				

*******************************************************************/


-- Delete the ArchiveDataOut834 Tables....
DELETE 	DO 
FROM	ArchiveDataOut834ACT DO


DELETE 	DO 
FROM	ArchiveDataOut834AK1 DO


DELETE 	DO 
FROM	ArchiveDataOut834AK2 DO


DELETE 	DO 
FROM	ArchiveDataOut834AK3 DO


DELETE 	DO 
FROM	ArchiveDataOut834AK4 DO


DELETE 	DO 
FROM	ArchiveDataOut834AK5 DO


DELETE 	DO 
FROM	ArchiveDataOut834AK9 DO


DELETE 	DO 
FROM	ArchiveDataOut834AMT DO


DELETE 	DO 
FROM	ArchiveDataOut834BGN DO

DELETE 	DO 
FROM	ArchiveDataOut834COB DO


DELETE 	DO 
FROM	ArchiveDataOut834DMG DO


DELETE 	DO 
FROM	ArchiveDataOut834DSB DO


DELETE 	DO 
FROM	ArchiveDataOut834DTP DO


DELETE 	DO 
FROM	ArchiveDataOut834GE DO


DELETE 	DO 
FROM	ArchiveDataOut834GS DO

DELETE 	DO 
FROM	ArchiveDataOut834HD DO


DELETE 	DO 
FROM	ArchiveDataOut834HLH DO

DELETE 	DO 
FROM	ArchiveDataOut834ICM DO

DELETE 	DO 
FROM	ArchiveDataOut834IDC DO


DELETE 	DO 
FROM	ArchiveDataOut834IEA DO

DELETE 	DO 
FROM	ArchiveDataOut834INS DO


DELETE 	DO 
FROM	ArchiveDataOut834ISA DO


DELETE 	DO 
FROM	ArchiveDataOut834LUI DO

DELETE 	DO 
FROM	ArchiveDataOut834LX DO


DELETE 	DO 
FROM	ArchiveDataOut834N1 DO


DELETE 	DO 
FROM	ArchiveDataOut834N3 DO


DELETE 	DO 
FROM	ArchiveDataOut834N4 DO


DELETE 	DO 
FROM	ArchiveDataOut834NM1 DO


DELETE 	DO 
FROM	ArchiveDataOut834PER DO


DELETE 	DO 
FROM	ArchiveDataOut834PLA DO


DELETE 	DO 
FROM	ArchiveDataOut834REF DO


DELETE 	DO 
FROM	ArchiveDataOut834SE DO


DELETE 	DO 
FROM	ArchiveDataOut834ST DO


DELETE 	DO 
FROM	ArchiveDataOut834TA1 DO

go
dba.stagetodbo
go
